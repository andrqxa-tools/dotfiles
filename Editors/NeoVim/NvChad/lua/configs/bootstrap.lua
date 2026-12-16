-- Headless first-run setup, called by install.sh / install.ps1 after `Lazy! sync`:
--   nvim --headless "+Lazy! sync" "+lua require('configs.bootstrap').run()" +qa
-- Waits for the mason tools and the tree-sitter parsers, so the first interactive start has
-- nothing left to download.
local M = {}

function M.run()
  require("lazy").load { plugins = { "mason.nvim", "nvim-treesitter" } }

  local mason_done = require("configs.mason").ensure()
  local ok = vim.wait(15 * 60 * 1000, mason_done, 500)
  print(ok and "mason: tools ready" or "mason: timed out, run :MasonInstallAll later")

  if vim.fn.executable "tree-sitter" == 1 then
    local task = require("nvim-treesitter").install(require("configs.treesitter").langs, { summary = true })
    task:wait(15 * 60 * 1000)
    print "tree-sitter: parsers ready"
  else
    print "tree-sitter: CLI not found, parsers skipped"
  end
end

return M
