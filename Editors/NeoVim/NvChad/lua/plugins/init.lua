return {
  -- NvChad normally lazy-loads which-key on the first leader press. On this
  -- setup that first Space only loads the plugin and is swallowed, so the
  -- menu appears only after pressing Space again. Load it at startup: leader
  -- mappings then work from the very first key press.
  {
    "folke/which-key.nvim",
    lazy = false,
  },

  {
    "stevearc/conform.nvim",
    event = "BufWritePre", -- format on save (see configs/conform.lua)
    opts = require "configs.conform",
  },

  -- nvim-treesitter `main` ignores NvChad's ensure_installed and never starts highlighting.
  -- It also compiles every parser with the `tree-sitter` CLI and a C compiler: without the CLI
  -- each startup printed a "tree-sitter build: ENOENT" error per language and installed nothing.
  -- install.sh / install.ps1 put the CLI on PATH; until then this stays quiet and highlights
  -- with whatever parsers already exist.
  {
    "nvim-treesitter/nvim-treesitter",
    lazy = false,
    config = function()
      local langs = require("configs.treesitter").langs
      if vim.fn.executable "tree-sitter" == 1 then
        require("nvim-treesitter").install(langs)
      else
        vim.schedule(function()
          local have = require("nvim-treesitter.config").get_installed()
          if #have < #langs then
            vim.notify("tree-sitter CLI not on PATH: parsers are not installed (run install.sh / install.ps1)",
              vim.log.levels.WARN)
          end
        end)
      end
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("user_ts_start", { clear = true }),
        callback = function() pcall(vim.treesitter.start) end,
      })
    end,
  },

  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
  },

  -- ── Tools: gopls/delve/…, lua_ls/stylua, clangd, codelldb. mason v2 has no
  --    ensure_installed any more — configs/mason.lua installs what is not on
  --    PATH yet. Loaded after startup so a fresh machine fills itself in. ──
  {
    "mason-org/mason.nvim",
    event = "VeryLazy",
    config = function(_, opts)
      require("mason").setup(opts)
      vim.api.nvim_create_user_command("MasonInstallAll", function()
        require("configs.mason").ensure()
      end, { desc = "Install every tool from configs/mason.lua that is not on PATH" })
      require("configs.mason").ensure { quiet = true }
    end,
  },

  -- ── Rust: rust-analyzer, cargo runnables/tests, codelldb debugging ──
  --    (configs/rust.lua). The plugin is a filetype plugin and lazy-loads
  --    itself, which is why lazy = false is what its README asks for.
  {
    "mrcjkb/rustaceanvim",
    version = "^9",
    lazy = false,
    init = function()
      require "configs.rust"
    end,
  },

  -- Cargo.toml: crate versions inline, completion of crate names and features
  {
    "saecki/crates.nvim",
    event = "BufRead Cargo.toml",
    opts = {
      lsp = { enabled = true, actions = true, completion = true, hover = true },
    },
  },

  -- ── Debugging: Go (delve), Rust (rustaceanvim), C (gdb / codelldb), Oberon ─
  {
    "mfussenegger/nvim-dap",
    ft = { "go", "c", "cpp", "asm", "rust", "oberon" },
    dependencies = {
      {
        "leoluz/nvim-dap-go",
        opts = {
          -- Extra entry in the :DapContinue picker: attach to a service
          -- already running under headless delve in a neighbouring pane:
          --   dlv debug --headless --listen=127.0.0.1:38697 --accept-multiclient .
          -- dap-go connects to the given host:port instead of spawning dlv.
          dap_configurations = {
            {
              type = "go",
              name = "Attach to headless dlv (127.0.0.1:38697)",
              mode = "remote",
              request = "attach",
              host = "127.0.0.1",
              port = 38697,
            },
          },
        },
      },
      { "rcarriga/nvim-dap-ui", dependencies = { "nvim-neotest/nvim-nio" }, opts = {} },
    },
    config = function()
      -- dap-ui opens/closes with the debug session; <leader>du toggles it manually.
      local dap, dapui = require "dap", require "dapui"
      dap.listeners.after.event_initialized["dapui"] = function()
        dapui.open()
      end
      dap.listeners.before.event_terminated["dapui"] = function()
        dapui.close()
      end
      dap.listeners.before.event_exited["dapui"] = function()
        dapui.close()
      end

      -- ── C / ARM assembly (Bootlin debugging labs, RPi2) ───────────
      -- GDB speaks DAP itself since version 14 (`--interpreter=dap`), so there is no
      -- separate adapter binary to install and no cpptools/codelldb in the tree.
      --   $GDB     -- a cross gdb, e.g. buildroot's output/host/bin/aarch64-linux-gdb;
      --              falls back to gdb-multiarch, which is what the labs install.
      --   $SYSROOT -- the target's libraries (buildroot output/staging). Without it a
      --              remote session has no libc symbols and every backtrace stops at
      --              the call into the library. Read at startup, so export it in the
      --              shell (or a profile.d snippet) before launching nvim.
      local gdb = vim.env.GDB
      if not gdb or gdb == "" then
        gdb = vim.fn.executable "gdb-multiarch" == 1 and "gdb-multiarch" or "gdb"
      end

      local gdb_args = { "--interpreter=dap", "--eval-command", "set print pretty on" }
      if vim.env.SYSROOT and vim.env.SYSROOT ~= "" then
        vim.list_extend(gdb_args, { "--eval-command", "set sysroot " .. vim.env.SYSROOT })
      end

      dap.adapters.gdb = { type = "executable", command = gdb, args = gdb_args }

      -- codelldb (mason) for C too: it is what Windows has instead of a DAP-capable gdb, and it
      -- debugs clang-built binaries everywhere. rustaceanvim registers its own for Rust.
      if vim.fn.executable "codelldb" == 1 then
        dap.adapters.codelldb = {
          type = "executable",
          command = vim.fn.exepath "codelldb",
          detached = vim.fn.has "win32" == 0,
        }
      end

      -- The binary is asked for even on a remote attach: gdb-multiarch cannot guess the
      -- target's architecture, and the file is what tells it this is ARM (labs, p. 1056).
      local function ask_binary()
        return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
      end

      local c_configs = {
        {
          name = "Launch a local binary",
          type = "gdb",
          request = "launch",
          program = ask_binary,
          cwd = "${workspaceFolder}",
          stopAtBeginningOfMainSubprogram = false,
        },
        {
          -- One entry for every remote target the course uses, because they differ only
          -- in this string: `gdbserver --multi :2000` on the board, valgrind's vgdb on
          -- :1234, and kgdb on the serial line as /dev/pts/N.
          name = "Attach to a remote target (gdbserver / vgdb / kgdb)",
          type = "gdb",
          request = "attach",
          program = ask_binary,
          cwd = "${workspaceFolder}",
          target = function()
            return vim.fn.input("Target (host:port or /dev/pts/N): ", "192.168.0.100:2000")
          end,
        },
      }

      if dap.adapters.codelldb then
        table.insert(c_configs, 1, {
          name = "Launch a local binary (codelldb)",
          type = "codelldb",
          request = "launch",
          program = ask_binary,
          cwd = "${workspaceFolder}",
          stopOnEntry = false,
        })
      end

      dap.configurations.c = c_configs
      dap.configurations.cpp = c_configs
      dap.configurations.asm = c_configs
    end,
  },

  -- ── In-buffer test running (neotest: gotestsum for Go, cargo for Rust) ─
  {
    "nvim-neotest/neotest",
    ft = { "go", "rust" },
    dependencies = {
      "nvim-neotest/nvim-nio",
      "nvim-lua/plenary.nvim",
      "fredrikaverpil/neotest-golang",
    },
    config = function()
      require("neotest").setup {
        adapters = {
          require "neotest-golang" { runner = vim.fn.executable "gotestsum" == 1 and "gotestsum" or "go" },
          require "rustaceanvim.neotest",
        },
      }
    end,
  },

  -- ── Go helpers: struct tags, if-err, impl, tests ──────────────────
  {
    "olexsmir/gopher.nvim",
    ft = "go",
    dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
    opts = {},
    build = function()
      vim.cmd [[silent! GoInstallDeps]]
    end,
  },

  -- ── Full-repo diff browser: clickable changed-files tree +
  --    side-by-side diffs (GUI-style view of what claude/codex edited) ─
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory" },
    opts = {},
  },

  -- ── Module outline in a side panel (Active Oberon: what PET's Program
  --    Structure panel shows). The LSP sends the tree in SOURCE order with
  --    an `IMPORT (n)` group and a `*` on what the module exports; a
  --    Telescope picker flattens and sorts that away, a panel keeps it.
  --    Not filtered by kind on purpose: constants, variables and record
  --    fields are exactly what one looks for in an Oberon module. ─────
  {
    "hedyhli/outline.nvim",
    cmd = { "Outline", "OutlineOpen" },
    opts = {
      outline_window = { width = 30, relative_width = false, auto_close = false },
      outline_items = { show_symbol_details = false },
      symbol_folding = { autofold_depth = false },
    },
  },

  -- ── Seamless nvim <-> tmux/psmux pane navigation ──────────────────
  {
    "christoomey/vim-tmux-navigator",
    lazy = false,
    init = function()
      vim.g.tmux_navigator_no_mappings = 1 -- keymaps are set in mappings.lua
    end,
  },
}
