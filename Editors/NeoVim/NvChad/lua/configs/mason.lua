-- Tools mason installs, and the code that actually installs them.
--
-- mason.nvim v2 dropped `ensure_installed`, and NvChad 2.5 no longer has :MasonInstallAll, so a
-- list handed to mason's opts is silently ignored: on a fresh machine gopls never arrived and Go
-- buffers had no language server. This module does the job itself.
--
-- A tool already on PATH is left alone: rust-analyzer comes from rustup (it has to match the
-- toolchain), clangd/clang-format usually from the distro, and on Termux everything comes from
-- `pkg` / `go install` (install.sh), because mason's prebuilt binaries are glibc and do not run on
-- Android. So on Termux mason installs nothing at all.

local M = {}

-- mason package -> the executable it provides
M.tools = {
  -- Go
  { "gopls", "gopls" },
  { "delve", "dlv" },
  { "goimports", "goimports" },
  { "gofumpt", "gofumpt" },
  { "gomodifytags", "gomodifytags" },
  { "impl", "impl" },
  { "gotestsum", "gotestsum" }, -- the neotest-golang runner
  -- Lua (this config itself; lua_ls is enabled by NvChad)
  { "lua-language-server", "lua-language-server" },
  { "stylua", "stylua" },
  -- C
  -- clangd only: mason's clang-format is a pip package and fails without python3-venv,
  -- so clang-format comes from the system (install.sh / install.ps1).
  { "clangd", "clangd" },
  -- Rust + C debugging (rustaceanvim detects it in mason's bin on its own)
  { "codelldb", "codelldb" },
}

M.is_termux = (vim.env.TERMUX_VERSION ~= nil) or ((vim.env.PREFIX or ""):find("com.termux", 1, true) ~= nil)

local function missing()
  local out = {}
  for _, t in ipairs(M.tools) do
    if vim.fn.executable(t[2]) == 0 then
      out[#out + 1] = t[1]
    end
  end
  return out
end

--- Install every tool that is not on PATH yet. Returns a function that reports whether all
--- started installs have finished, so a headless caller can vim.wait() on it.
---@param opts? { quiet?: boolean }
function M.ensure(opts)
  opts = opts or {}
  if M.is_termux then
    return function()
      return true
    end
  end
  local todo = missing()
  if #todo == 0 then
    return function()
      return true
    end
  end

  local done, pending = false, 0
  local registry = require "mason-registry"
  registry.refresh(function()
    for _, name in ipairs(todo) do
      local ok, pkg = pcall(registry.get_package, name)
      if ok and not pkg:is_installed() and not pkg:is_installing() then
        pending = pending + 1
        if not opts.quiet then
          vim.notify("mason: installing " .. name, vim.log.levels.INFO)
        end
        pkg:install({}, function(success, err)
          pending = pending - 1
          if not success then
            vim.schedule(function()
              vim.notify(("mason: %s failed: %s"):format(name, tostring(err)), vim.log.levels.WARN)
            end)
          end
        end)
      end
    end
    done = true
  end)

  return function()
    return done and pending == 0
  end
end

return M
