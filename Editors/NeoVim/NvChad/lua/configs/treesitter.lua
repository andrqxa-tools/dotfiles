-- Parsers nvim-treesitter (main) installs. Shared by plugins/init.lua and the headless
-- bootstrap (configs/bootstrap.lua), so install.sh fetches exactly what the editor asks for.
-- stylua: ignore
return {
  langs = {
    -- Go
    "go", "gomod", "gosum", "gowork",
    -- Rust
    "rust", "toml",
    -- C / ARM asm / build files
    "c", "cpp", "asm", "make", "cmake", "ini", "linkerscript",
    -- this config, docs, misc
    "lua", "vim", "vimdoc", "markdown", "markdown_inline", "json", "yaml", "bash",
  },
}
