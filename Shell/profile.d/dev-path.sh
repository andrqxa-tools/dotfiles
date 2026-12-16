# User-local tool directories, for bash/sh (zshrc puts the same ones on $path itself).
# Linked by install.sh. ~/.local/bin holds nvim and tree-sitter; ~/.cargo/bin rustup's tools;
# ~/go/bin what `go install` builds (gopls & co on Termux).
for _d in "$HOME/go/bin" "$HOME/.cargo/bin" "$HOME/.local/bin"; do
    case ":$PATH:" in
    *":$_d:"*) ;;
    *) [ -d "$_d" ] && PATH="$_d:$PATH" ;;
    esac
done
unset _d
export PATH
