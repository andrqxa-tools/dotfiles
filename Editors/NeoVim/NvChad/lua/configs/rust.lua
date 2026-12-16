-- rustaceanvim: rust-analyzer, runnables/testables/debuggables, macro expansion, hover actions.
-- It starts rust-analyzer itself — do NOT add rust_analyzer to vim.lsp.enable in lspconfig.lua,
-- two clients on one buffer is the classic way to get every diagnostic twice.
--
-- rust-analyzer is the one from PATH: rustup's component on Linux/Windows (it matches the
-- installed toolchain, mason's would not), `pkg install rust-analyzer` on Termux.
-- Debugging: codelldb from mason (Linux/Windows) or lldb-dap from `pkg install lldb` (Termux);
-- rustaceanvim finds either on its own.

local function map(bufnr, lhs, rhs, desc, mode)
  vim.keymap.set(mode or "n", lhs, rhs, { buffer = bufnr, silent = true, desc = "Rust: " .. desc })
end

-- tools.executor stays at its default (a terminal split); test_executor defaults to neotest,
-- which plugins/init.lua sets up with rustaceanvim's adapter, so <leader>tt works in Rust too.
vim.g.rustaceanvim = {
  server = {
    on_attach = function(_, bufnr)
      -- the same <leader>r* family the Oberon buffers use: run, build, test
      map(bufnr, "<leader>rr", function()
        vim.cmd.RustLsp "runnables"
      end, "runnables (cargo run …)")
      map(bufnr, "<leader>rR", function()
        vim.cmd.RustLsp { "runnables", bang = true }
      end, "rerun last runnable")
      map(bufnr, "<leader>rt", function()
        vim.cmd.RustLsp "testables"
      end, "testables (cargo test …)")
      map(bufnr, "<leader>rT", function()
        vim.cmd.RustLsp { "testables", bang = true }
      end, "rerun last test")
      map(bufnr, "<leader>rd", function()
        vim.cmd.RustLsp "debuggables"
      end, "debuggables (codelldb / lldb-dap)")
      map(bufnr, "<leader>rb", "<Cmd>split | terminal cargo build<CR>", "cargo build")
      map(bufnr, "<leader>rc", "<Cmd>split | terminal cargo clippy --all-targets<CR>", "cargo clippy")
      map(bufnr, "<leader>re", function()
        vim.cmd.RustLsp "expandMacro"
      end, "expand macro")
      map(bufnr, "<leader>rm", function()
        vim.cmd.RustLsp "openCargo"
      end, "open Cargo.toml")
      map(bufnr, "<leader>rp", function()
        vim.cmd.RustLsp "parentModule"
      end, "parent module")
      map(bufnr, "<leader>rx", function()
        vim.cmd.RustLsp { "explainError", "current" }
      end, "explain error")
      map(bufnr, "<leader>df", function()
        vim.cmd.RustLsp { "renderDiagnostic", "current" }
      end, "diagnostic as cargo shows it")
      map(bufnr, "<leader>ca", function()
        vim.cmd.RustLsp "codeAction"
      end, "code action (grouped)", { "n", "x" })
      map(bufnr, "K", function()
        vim.cmd.RustLsp { "hover", "actions" }
      end, "hover with actions")
    end,
    default_settings = {
      ["rust-analyzer"] = {
        cargo = { allFeatures = true },
        -- clippy on save instead of plain `cargo check`
        check = { command = "clippy" },
        procMacro = { enable = true },
        inlayHints = {
          lifetimeElisionHints = { enable = "skip_trivial" },
          closureReturnTypeHints = { enable = "with_block" },
        },
      },
    },
  },
}
