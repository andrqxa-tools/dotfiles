<#
.SYNOPSIS
  One-command setup of the Neovim development environment on Windows: Neovim + this NvChad
  config, tree-sitter CLI, and the toolchains it is wired for — Go, Rust, C, Active Oberon.

.DESCRIPTION
  From anywhere (clones the repo into $HOME\dotfiles, or updates it):
    irm https://raw.githubusercontent.com/andrqxa-tools/dotfiles/master/install.ps1 | iex
  From a checkout:
    .\install.ps1                      # everything
    .\install.ps1 -Skip a2,fonts       # or $env:DOTFILES_SKIP = "a2,fonts" before `irm | iex`

  Steps: packages nvim treesitter config go rust c a2 fonts bootstrap
  Nothing needs an elevated prompt except what winget itself asks for (Build Tools, LLVM).
  Re-running is safe: every step checks what is already there.
  Linux / WSL / Termux: install.sh does the same.
#>
# A plain param block, no [CmdletBinding()]: the script also runs as text through `iex`.
# To pass -Skip that way:  & ([scriptblock]::Create((irm <url>/install.ps1))) -Skip a2,fonts
param(
  [string[]]$Skip = @()
)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
# The sub-installers are .ps1 files; a default "Restricted" policy would refuse to run them.
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force

$RepoUrl = if ($env:DOTFILES_REPO) { $env:DOTFILES_REPO } else { "https://github.com/andrqxa-tools/dotfiles.git" }
if ($env:DOTFILES_SKIP) { $Skip += $env:DOTFILES_SKIP.Split(",") }
$Skip = $Skip | ForEach-Object { $_.Split(",") } | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ }

function Want($step) { -not ($Skip -contains $step) }
function Say($msg) { Write-Host ""; Write-Host "==> $msg" -ForegroundColor Cyan }
function Have($cmd) { [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }

# Steps that fail are reported and the rest still runs.
function Try-Step($name, [scriptblock]$block) {
  try { & $block } catch { Write-Warning "step '$name' failed: $($_.Exception.Message) (continuing)" }
}

# winget changes the persistent PATH, not this session's: re-read it after every install.
function Refresh-Path {
  $machine = [Environment]::GetEnvironmentVariable("Path", "Machine")
  $user = [Environment]::GetEnvironmentVariable("Path", "User")
  $env:Path = "$user;$machine"
  foreach ($v in "GOROOT", "GOPATH", "A2_HOME", "A2_OB", "A2_SYMS") {
    $val = [Environment]::GetEnvironmentVariable($v, "User")
    if ($val) { Set-Item "env:$v" $val }
  }
}

function Add-UserPath($dir) {
  $user = [Environment]::GetEnvironmentVariable("Path", "User")
  $parts = @()
  if ($user) { $parts = $user.Split(";") | Where-Object { $_ } }
  if ($parts -notcontains $dir) {
    [Environment]::SetEnvironmentVariable("Path", (@($dir) + $parts) -join ";", "User")
  }
  Refresh-Path
}

function Winget-Install($id, [string[]]$extra = @()) {
  $listed = winget list --id $id --exact --accept-source-agreements 2>$null | Out-String
  if ($listed -match [regex]::Escape($id)) { Write-Host "  $id already installed"; return }
  Write-Host "  winget install $id"
  winget install --id $id --exact --silent --accept-package-agreements --accept-source-agreements @extra
  if ($LASTEXITCODE -ne 0) { Write-Warning "winget could not install $id (exit $LASTEXITCODE)" }
  Refresh-Path
}

if (-not (Have winget)) {
  throw "winget is missing. Install 'App Installer' from the Microsoft Store, then run this again."
}

# --- the checkout -------------------------------------------------------------------------
# Run as a file inside the repo: use it. Piped through iex: clone (or update) $HOME\dotfiles.
$Here = $PSScriptRoot
if ($Here -and (Test-Path (Join-Path $Here "Editors\NeoVim\NvChad"))) {
  $Dotfiles = $Here
} else {
  $Dotfiles = if ($env:DOTFILES) { $env:DOTFILES } else { Join-Path $HOME "dotfiles" }
  if (-not (Have git)) { Winget-Install "Git.Git" }
  if (Test-Path (Join-Path $Dotfiles ".git")) {
    Say "Updating $Dotfiles"
    git -C $Dotfiles pull --ff-only
    if ($LASTEXITCODE -ne 0) { Write-Warning "could not update $Dotfiles, using it as is" }
  } else {
    Say "Cloning $RepoUrl into $Dotfiles"
    git clone $RepoUrl $Dotfiles
    if ($LASTEXITCODE -ne 0) { throw "git clone failed" }
  }
}
$NvChad = Join-Path $Dotfiles "Editors\NeoVim\NvChad"
$Bin = Join-Path $env:LOCALAPPDATA "Programs\dotfiles-bin"
New-Item -ItemType Directory -Force -Path $Bin | Out-Null
Add-UserPath $Bin
Write-Host "dotfiles: $Dotfiles"

# --- 1. base packages ---------------------------------------------------------------------
function Step-Packages {
  Say "Base packages"
  Winget-Install "Git.Git"
  Winget-Install "BurntSushi.ripgrep.MSVC"
  Winget-Install "sharkdp.fd"
  # MSVC: the linker rustc's default (msvc) target needs, and the C compiler the tree-sitter CLI
  # builds parsers with. Only the VC tools workload, no IDE.
  $vswhere = Join-Path ${env:ProgramFiles(x86)} "Microsoft Visual Studio\Installer\vswhere.exe"
  $vc = $null
  if (Test-Path $vswhere) {
    $vc = & $vswhere -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
  }
  if ($vc) { Write-Host "  MSVC build tools: $vc" }
  else {
    Winget-Install "Microsoft.VisualStudio.2022.BuildTools" @(
      "--override", "--wait --passive --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended")
  }
}

# --- 2. Neovim ----------------------------------------------------------------------------
function Step-Nvim {
  Say "Neovim >= 0.12"
  Winget-Install "Neovim.Neovim"
  if (-not (Have nvim)) {
    $guess = Join-Path $env:ProgramFiles "Neovim\bin"
    if (Test-Path $guess) { Add-UserPath $guess }
  }
  nvim --version | Select-Object -First 1
}

# --- 3. tree-sitter CLI -------------------------------------------------------------------
function Step-TreeSitter {
  Say "tree-sitter CLI"
  if (Have tree-sitter) { tree-sitter --version; return }
  $arch = if ($env:PROCESSOR_ARCHITECTURE -eq "ARM64") { "arm64" } else { "x64" }
  $gz = Join-Path $env:TEMP "tree-sitter.gz"
  Invoke-WebRequest "https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-windows-$arch.gz" -OutFile $gz
  $in = [IO.File]::OpenRead($gz)
  $out = [IO.File]::Create((Join-Path $Bin "tree-sitter.exe"))
  try {
    $unzip = New-Object IO.Compression.GZipStream($in, [IO.Compression.CompressionMode]::Decompress)
    $unzip.CopyTo($out)
  } finally { $out.Close(); $in.Close() }
  Remove-Item $gz -Force
  tree-sitter --version
}

# --- 4. Neovim config ---------------------------------------------------------------------
# A directory junction, not a symlink: it needs neither admin rights nor Developer Mode.
function Step-Config {
  Say "Neovim config"
  $cfg = Join-Path $env:LOCALAPPDATA "nvim"
  $item = Get-Item $cfg -Force -ErrorAction SilentlyContinue
  if ($item -and $item.LinkType -and ($item.Target -contains $NvChad -or "$($item.Target)" -eq $NvChad)) {
    Write-Host "  already linked: $cfg"; return
  }
  if ($item) {
    $bak = "$cfg.pre-dotfiles"; $n = 0
    while (Test-Path $bak) { $n++; $bak = "$cfg.pre-dotfiles.$n" }
    $lock = Join-Path $cfg "lazy-lock.json"
    if (-not $item.LinkType -and (Test-Path $lock) -and -not (Test-Path (Join-Path $NvChad "lazy-lock.json"))) {
      Copy-Item $lock (Join-Path $NvChad "lazy-lock.json")   # keep the plugin versions it ran
    }
    if ($item.LinkType) { $item.Delete() } else { Move-Item $cfg $bak; Write-Host "  backed up $cfg -> $bak" }
  }
  New-Item -ItemType Junction -Path $cfg -Target $NvChad | Out-Null
  Write-Host "  linked $cfg -> $NvChad"
}

# --- 5. Go --------------------------------------------------------------------------------
function Step-Go {
  Say "Go"
  # gopls, delve, goimports, … come from mason on the first nvim start (configs/mason.lua)
  if (-not (Have go)) { & (Join-Path $Dotfiles "Go\go-install.ps1"); Refresh-Path }
  go version
}

# --- 6. Rust ------------------------------------------------------------------------------
function Step-Rust {
  Say "Rust"
  if (-not (Have rustup)) {
    Winget-Install "Rustlang.Rustup"
    Add-UserPath (Join-Path $HOME ".cargo\bin")
  }
  rustup default stable
  # the rust-analyzer in .cargo\bin is only rustup's proxy until the component is added
  rustup component add rust-analyzer rust-src rustfmt clippy
  rustc --version
  rust-analyzer --version
}

# --- 7. C ---------------------------------------------------------------------------------
function Step-C {
  Say "C toolchain (LLVM: clang, clangd, clang-format, lldb-dap)"
  Winget-Install "LLVM.LLVM"
  $llvm = Join-Path $env:ProgramFiles "LLVM\bin"
  if ((Test-Path $llvm) -and -not (Have clangd)) { Add-UserPath $llvm }
  foreach ($t in "clang", "clangd", "clang-format") {
    $c = Get-Command $t -ErrorAction SilentlyContinue
    Write-Host ("  {0}: {1}" -f $t, $(if ($c) { $c.Source } else { "missing (clangd also comes from mason)" }))
  }
  # Debugging C on Windows goes through codelldb (mason): there is no DAP-capable gdb here.
}

# --- 8. Active Oberon ---------------------------------------------------------------------
function Step-A2 {
  Say "Active Oberon SDK (minia2)"
  & (Join-Path $Dotfiles "A2\install-windows.ps1")
  Refresh-Path
}

# --- 9. fonts -----------------------------------------------------------------------------
function Step-Fonts {
  Say "JetBrainsMono Nerd Font"
  & (Join-Path $Dotfiles "Fonts\install-windows.ps1")
}

# --- 10. plugins, mason tools, parsers ----------------------------------------------------
function Step-Bootstrap {
  Say "Neovim plugins, mason tools and tree-sitter parsers (a few minutes on the first run)"
  nvim --headless "+Lazy! sync" +qa
  nvim --headless "+lua local ok, b = pcall(require, 'configs.bootstrap'); if not ok then io.stderr:write(tostring(b)); vim.cmd 'cq 1' end; b.run()" +qa
  if ($LASTEXITCODE -ne 0) { throw "the Neovim config did not load (exit $LASTEXITCODE)" }
}

# config before a2, the same order as install.sh
if (Want "packages") { Try-Step "packages" { Step-Packages } }
if (Want "nvim") { Try-Step "nvim" { Step-Nvim } }
if (Want "treesitter") { Try-Step "treesitter" { Step-TreeSitter } }
if (Want "config") { Step-Config }
if (Want "go") { Try-Step "go" { Step-Go } }
if (Want "rust") { Try-Step "rust" { Step-Rust } }
if (Want "c") { Try-Step "c" { Step-C } }
if (Want "a2") { Try-Step "a2" { Step-A2 } }
if (Want "fonts") { Try-Step "fonts" { Step-Fonts } }
if (Want "bootstrap") { Try-Step "bootstrap" { Step-Bootstrap } }

Say "Done"
Write-Host "Open a NEW terminal (PATH, GOROOT and A2_* are set there), then: nvim"
Write-Host "Inside nvim, :checkhealth vim.lsp and :Mason show what is in place."
