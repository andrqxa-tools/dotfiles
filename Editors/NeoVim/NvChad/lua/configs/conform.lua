local options = {
  formatters_by_ft = {
    lua = { "stylua" },
    -- goimports fixes imports, gofumpt the stricter style gopls is set to (gofumpt = true)
    go = { "goimports", "gofumpt" },
    -- C: on demand only (<leader>fm), see format_on_save below
    c = { "clang-format" },
    cpp = { "clang-format" },
    rust = { "rustfmt" },
  },

  -- Format on save everywhere EXCEPT C and Active Oberon. The lab sources, the kernel and
  -- buildroot are upstream trees with their own style: a save would rewrite the whole file
  -- and bury the one line actually being debugged. Oberon has no formatter here, so the save
  -- fell through to `ob lsp`, whose textDocument/formatting REPRINTS the module from the AST:
  -- the header comment moves under MODULE and string literals come back escaped and
  -- uncompilable. <leader>fm still formats either by hand.
  format_on_save = function(bufnr)
    if vim.tbl_contains({ "c", "cpp", "oberon" }, vim.bo[bufnr].filetype) then
      return nil
    end
    return { timeout_ms = 1000, lsp_format = "fallback" }
  end,
}

return options
