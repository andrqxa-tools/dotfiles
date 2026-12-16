#!/usr/bin/env bash
# One-command setup of the Neovim development environment on Linux (incl. WSL) and Termux:
# Neovim >= 0.12 + this NvChad config, tree-sitter CLI, and the toolchains it is wired for —
# Go, Rust, C, Active Oberon.
#
#   curl -fsSL https://raw.githubusercontent.com/andrqxa-tools/dotfiles/master/install.sh | bash
#   ./install.sh                       # from a checkout
#   ./install.sh --skip a2,fonts       # or DOTFILES_SKIP=a2,fonts
#
# Steps (each can be skipped): packages nvim treesitter go rust c a2 fonts config bootstrap
# Re-running is safe: every step checks what is already there.
# Windows: install.ps1 does the same.
set -euo pipefail

REPO_URL=${DOTFILES_REPO:-https://github.com/andrqxa-tools/dotfiles.git}
SKIP=",${DOTFILES_SKIP:-},"
NVIM_MIN=0.12

usage() {
    cat <<'USAGE'
install.sh — Neovim + Go/Rust/C/Active Oberon development setup for Linux, WSL and Termux.

  --skip a,b,c   skip steps (also DOTFILES_SKIP=a,b,c); --no-<step> skips one
  -h, --help     this text

steps: packages nvim treesitter config go rust c a2 fonts bootstrap
env:   DOTFILES (clone target, default ~/dotfiles), DOTFILES_REPO (clone URL)
USAGE
    exit 0
}

while [ $# -gt 0 ]; do
    case $1 in
        --skip) SKIP="$SKIP$2,"; shift 2 ;;
        --skip=*) SKIP="$SKIP${1#--skip=},"; shift ;;
        --no-*) SKIP="$SKIP${1#--no-},"; shift ;;
        -h|--help) usage ;;
        *) echo "unknown argument: $1 (see --help)" >&2; exit 2 ;;
    esac
done

want() { case $SKIP in *",$1,"*) return 1 ;; *) return 0 ;; esac; }
say() { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
have() { command -v "$1" >/dev/null 2>&1; }
# A failing optional step must not abort the rest of the setup. The step runs in a subshell with
# errexit on: inside `step || warn` bash would ignore set -e and plough on after the first error.
try() {
    local rc
    set +e
    ( set -e; "$@" )
    rc=$?
    set -e
    [ "$rc" -eq 0 ] || warn "step failed: $* (continuing)"
}

# --- platform -----------------------------------------------------------------------------
if [ -n "${TERMUX_VERSION:-}" ] || case ${PREFIX:-} in *com.termux*) true ;; *) false ;; esac; then
    OS=termux
elif [ "$(uname -s)" = Linux ]; then
    OS=linux
else
    echo "Unsupported system $(uname -s). On Windows use install.ps1." >&2
    exit 1
fi
IS_WSL=0
grep -qi microsoft /proc/version 2>/dev/null && IS_WSL=1

case $(uname -m) in
    x86_64|amd64) ARCH=x64; NVIM_ARCH=x86_64 ;;
    aarch64|arm64) ARCH=arm64; NVIM_ARCH=arm64 ;;
    armv7l|armhf) ARCH=arm; NVIM_ARCH= ;;
    *) ARCH=; NVIM_ARCH= ;;
esac

SUDO=
if [ "$OS" = linux ] && [ "$(id -u)" -ne 0 ]; then
    have sudo && SUDO=sudo || warn "no sudo: system packages will be skipped"
fi

PM=
if [ "$OS" = termux ]; then PM=pkg
elif have apt-get; then PM=apt
elif have dnf; then PM=dnf
elif have pacman; then PM=pacman
elif have zypper; then PM=zypper
fi

pm_install() {
    [ $# -gt 0 ] || return 0
    case $PM in
        pkg) pkg install -y "$@" ;;
        apt) $SUDO apt-get install -y --no-install-recommends "$@" ;;
        dnf) $SUDO dnf install -y "$@" ;;
        pacman) $SUDO pacman -S --needed --noconfirm "$@" ;;
        zypper) $SUDO zypper --non-interactive install "$@" ;;
        *) warn "no known package manager; install by hand: $*"; return 1 ;;
    esac
}

# Install the packages one by one, so a name missing from one distro does not sink the rest.
pm_each() {
    local p
    for p in "$@"; do
        echo "  installing $p"
        pm_install "$p" >/dev/null 2>&1 || warn "package not installed: $p"
    done
}

mkdir -p "$HOME/.local/bin"
# Everything the steps install, visible to the later steps (they run in subshells).
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:/opt/programming/go/bin:$HOME/go/bin:$PATH"

# --- the checkout -------------------------------------------------------------------------
# Run from a checkout: use it. Piped from curl: clone (or update) one into $DOTFILES.
here=
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
    here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
fi
if [ -n "$here" ] && [ -d "$here/Editors/NeoVim/NvChad" ]; then
    DOTFILES=$here
else
    DOTFILES=${DOTFILES:-$HOME/dotfiles}
    have git || pm_install git
    if [ -d "$DOTFILES/.git" ]; then
        say "Updating $DOTFILES"
        git -C "$DOTFILES" pull --ff-only || warn "could not update $DOTFILES, using it as is"
    else
        say "Cloning $REPO_URL into $DOTFILES"
        git clone "$REPO_URL" "$DOTFILES"
    fi
fi
NVCHAD=$DOTFILES/Editors/NeoVim/NvChad
echo "dotfiles: $DOTFILES ($OS$([ "$IS_WSL" = 1 ] && echo ' on WSL'), $(uname -m))"

# --- 1. base packages ---------------------------------------------------------------------
step_packages() {
    say "Base packages"
    case $PM in
        pkg)
            pkg update -y
            pm_install git curl unzip tar gzip ripgrep fd make clang neovim tree-sitter termux-api ;;
        apt)
            $SUDO apt-get update
            pm_install git curl ca-certificates unzip tar gzip ripgrep fd-find build-essential
            # Debian names it fdfind
            have fd || { have fdfind && ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"; } ;;
        dnf) pm_install git curl unzip tar gzip ripgrep fd-find gcc make ;;
        pacman) pm_install git curl unzip tar gzip ripgrep fd base-devel ;;
        zypper) pm_install git curl unzip tar gzip ripgrep fd gcc make ;;
        *) warn "unknown package manager: install git curl unzip ripgrep fd gcc make yourself" ;;
    esac
    # WSL: the clipboard (clipboard=unnamedplus) goes through win32yank, nvim finds it on PATH
    if [ "$IS_WSL" = 1 ] && ! have win32yank.exe && [ "$ARCH" = x64 ]; then
        local tmp; tmp=$(mktemp -d)
        curl -fsSL -o "$tmp/w.zip" https://github.com/equalsraf/win32yank/releases/latest/download/win32yank-x64.zip \
            && unzip -oq "$tmp/w.zip" win32yank.exe -d "$HOME/.local/bin" \
            && chmod +x "$HOME/.local/bin/win32yank.exe" && echo "win32yank installed"
        rm -rf "$tmp"
    fi
}

# --- 2. Neovim >= 0.12 --------------------------------------------------------------------
nvim_ok() {
    have nvim || return 1
    local v; v=$(nvim --version | sed -n '1s/^NVIM v\([0-9]*\.[0-9]*\).*/\1/p')
    [ -n "$v" ] && [ "$(printf '%s\n%s\n' "$NVIM_MIN" "$v" | sort -V | head -1)" = "$NVIM_MIN" ]
}

step_nvim() {
    say "Neovim >= $NVIM_MIN"
    if nvim_ok; then nvim --version | head -1; return; fi
    if [ "$OS" = termux ]; then
        pkg install -y neovim
        nvim_ok || warn "Termux's neovim is older than $NVIM_MIN; rustaceanvim and nvim-treesitter need $NVIM_MIN"
        return
    fi
    # Distro packages lag behind (Debian/Ubuntu ship 0.9/0.10): take the official release.
    [ -n "$NVIM_ARCH" ] || { warn "no Neovim release build for $(uname -m); install >= $NVIM_MIN yourself"; return 1; }
    local dest=$HOME/.local/opt tarball=nvim-linux-$NVIM_ARCH.tar.gz
    mkdir -p "$dest"
    curl -fL "https://github.com/neovim/neovim/releases/latest/download/$tarball" -o "$dest/$tarball"
    rm -rf "$dest/nvim-linux-$NVIM_ARCH"
    tar -C "$dest" -xzf "$dest/$tarball" && rm -f "$dest/$tarball"
    ln -sf "$dest/nvim-linux-$NVIM_ARCH/bin/nvim" "$HOME/.local/bin/nvim"
    hash -r
    nvim --version | head -1
    case $(command -v nvim) in "$HOME/.local/bin/nvim") ;; *) warn "an older nvim is ahead of ~/.local/bin on PATH: $(command -v nvim)" ;; esac
}

# --- 3. tree-sitter CLI (nvim-treesitter main compiles parsers with it) -------------------
step_treesitter() {
    say "tree-sitter CLI"
    if have tree-sitter; then tree-sitter --version; return; fi
    if [ "$OS" = termux ]; then pkg install -y tree-sitter; return; fi
    # The release binaries are glibc builds — fine on Linux, useless on Termux (hence pkg there).
    [ -n "$ARCH" ] || { warn "no tree-sitter build for $(uname -m): cargo install --locked tree-sitter-cli"; return 1; }
    curl -fsSL "https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-linux-$ARCH.gz" \
        | gunzip > "$HOME/.local/bin/tree-sitter"
    chmod +x "$HOME/.local/bin/tree-sitter"
    tree-sitter --version
}

# --- 4. Go --------------------------------------------------------------------------------
GO_TOOLS=(
    golang.org/x/tools/gopls@latest
    golang.org/x/tools/cmd/goimports@latest
    mvdan.cc/gofumpt@latest
    github.com/fatih/gomodifytags@latest
    github.com/josharian/impl@latest
    gotest.tools/gotestsum@latest
    github.com/go-delve/delve/cmd/dlv@latest
)

step_go() {
    say "Go"
    if [ "$OS" = termux ]; then
        have go || pkg install -y golang
        # mason's binaries do not run on Android; build the tools natively instead.
        local t; for t in "${GO_TOOLS[@]}"; do
            echo "go install $t"; go install "$t" || warn "go install $t failed"
        done
    else
        # mason installs gopls/delve/… on the first nvim start (configs/mason.lua)
        have go || bash "$DOTFILES/Go/go-install.sh"
    fi
    go version
}

# --- 5. Rust ------------------------------------------------------------------------------
step_rust() {
    say "Rust"
    if [ "$OS" = termux ]; then
        # lldb brings lldb-dap, which rustaceanvim uses for debugging when codelldb is absent
        pm_install rust rust-analyzer lldb
    else
        if ! have rustup; then
            curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \
                | sh -s -- -y --profile minimal --component rust-analyzer,rust-src,rustfmt,clippy
        fi
        . "$HOME/.cargo/env" 2>/dev/null || true
        # rustup puts a rust-analyzer proxy in ~/.cargo/bin even when the component is missing,
        # and the proxy fails with "Unknown binary": always add the components explicitly.
        rustup component add rust-analyzer rust-src rustfmt clippy
    fi
    rustc --version
    rust-analyzer --version || warn "rust-analyzer does not run"
}

# --- 6. C ---------------------------------------------------------------------------------
step_c() {
    say "C toolchain (clang, clangd, clang-format, gdb)"
    case $PM in
        pkg) pm_each clang gdb lldb ;;   # Termux's clang carries clangd and clang-format
        apt) pm_each clang clangd clang-format gdb gdb-multiarch bear ;;
        dnf) pm_each clang clang-tools-extra gdb bear ;;
        pacman) pm_each clang gdb bear ;;
        zypper) pm_each clang clang-tools gdb ;;
    esac
    local t; for t in clang clangd clang-format gdb; do
        have "$t" && echo "  $t: $(command -v "$t")" || echo "  $t: missing (clangd also comes from mason)"
    done
}

# --- 7. Active Oberon ---------------------------------------------------------------------
step_a2() {
    say "Active Oberon SDK (minia2)"
    sh "$DOTFILES/A2/install-unix.sh"
}

# --- 8. fonts -----------------------------------------------------------------------------
step_fonts() {
    say "JetBrainsMono Nerd Font"
    if [ "$OS" = termux ]; then
        bash "$DOTFILES/Fonts/install-termux.sh"
    elif [ "$IS_WSL" = 1 ]; then
        echo "WSL: the font belongs to the Windows terminal — run Fonts/install-windows.ps1 there."
    elif have fc-cache; then
        bash "$DOTFILES/Fonts/install-linux.sh" >/dev/null && echo "installed"
    else
        echo "no fontconfig (headless box?): skipped"
    fi
}

# --- 9. shell environment + the Neovim config ---------------------------------------------
ensure_profile_d() {
    local rc=$1
    [ -f "$rc" ] || return 0
    grep -q '\.config/profile\.d' "$rc" && return 0
    cat >> "$rc" <<'EOF'

# >>> ~/.config/profile.d loader >>>
if [ -d "$HOME/.config/profile.d" ]; then
  for f in "$HOME/.config/profile.d/"*.sh; do
    [ -r "$f" ] && . "$f"
  done
fi
# <<< ~/.config/profile.d loader <<<
EOF
    echo "  profile.d loader added to $rc"
}

link_with_backup() {
    local src=$1 dst=$2
    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
        echo "  already linked: $dst"; return
    fi
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        local bak=$dst.pre-dotfiles n=0
        while [ -e "$bak" ] || [ -L "$bak" ]; do n=$((n + 1)); bak=$dst.pre-dotfiles.$n; done
        mv "$dst" "$bak"
        echo "  backed up $dst -> $bak"
    fi
    mkdir -p "$(dirname "$dst")"
    ln -s "$src" "$dst"
    echo "  linked $dst -> $src"
}

step_config() {
    say "Shell environment and Neovim config"
    mkdir -p "$HOME/.config/profile.d"
    ln -sfn "$DOTFILES/Shell/profile.d/dev-path.sh" "$HOME/.config/profile.d/dev-path.sh"
    ensure_profile_d "$HOME/.bashrc"
    ensure_profile_d "$HOME/.profile"
    ensure_profile_d "$HOME/.zshrc"

    # The whole directory, not single files: lua/, after/, ftdetect/ and syntax/ are all
    # loaded by nvim, and a repo update then reaches the editor without re-linking anything.
    local cfg=${XDG_CONFIG_HOME:-$HOME/.config}/nvim
    local old_lock=
    [ -f "$cfg/lazy-lock.json" ] && [ ! -L "$cfg" ] && old_lock=$(mktemp) && cp "$cfg/lazy-lock.json" "$old_lock"
    link_with_backup "$NVCHAD" "$cfg"
    # keep the plugin versions the machine already ran, if the checkout has none yet
    if [ -n "$old_lock" ]; then
        [ -f "$NVCHAD/lazy-lock.json" ] || cp "$old_lock" "$NVCHAD/lazy-lock.json"
        rm -f "$old_lock"
    fi
}

# --- 10. plugins, mason tools, parsers ----------------------------------------------------
step_bootstrap() {
    say "Neovim plugins, mason tools and tree-sitter parsers (a few minutes on the first run)"
    have nvim || { warn "nvim missing, skipped"; return 1; }
    # nvim exits 0 after a failed +command, so the bootstrap reports a broken config with :cq
    nvim --headless "+Lazy! sync" +qa
    nvim --headless "+lua local ok, b = pcall(require, 'configs.bootstrap')
        if not ok then io.stderr:write(tostring(b) .. '\\n') vim.cmd 'cq 1' end
        b.run()" +qa
    echo
}

# config before a2: the A2 installer links into ~/.config/nvim, which must already be the repo's.
want packages && try step_packages
want nvim && try step_nvim
want treesitter && try step_treesitter
want config && step_config
want go && try step_go
want rust && try step_rust
want c && try step_c
want a2 && try step_a2
want fonts && try step_fonts
want bootstrap && try step_bootstrap

say "Done"
echo "Open a new shell (PATH and the A2_* variables are set there), then: nvim"
echo "Inside nvim, :checkhealth vim.lsp and :Mason show what is in place."
