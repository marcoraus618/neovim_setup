#!/usr/bin/env bash
#
# install.sh — reproduce this Neovim setup on a fresh Ubuntu/Debian system.
#
#   git clone <this-repo> ~/neovim_setup
#   cd ~/neovim_setup
#   ./install.sh
#
# Idempotent: safe to re-run. Backs up any existing ~/.config/nvim.
#
set -euo pipefail

NVIM_VERSION="v0.10.3"
NVIM_TARBALL="nvim-linux64.tar.gz"          # asset name used up to v0.10.3
NVIM_URL="https://github.com/neovim/neovim/releases/download/${NVIM_VERSION}/${NVIM_TARBALL}"
NVIM_OPT="/opt/nvim-linux64"
NVIM_BIN="${NVIM_OPT}/bin/nvim"

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_SRC="${REPO_DIR}/nvim"
CONFIG_DST="${HOME}/.config/nvim"

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }

# --- sudo helper (works whether or not you're already root) -------------------
SUDO=""
if [ "$(id -u)" -ne 0 ]; then
  if command -v sudo >/dev/null 2>&1; then SUDO="sudo"; else
    warn "Not root and sudo not found; system-package steps may fail."
  fi
fi

# --- 0. sanity ---------------------------------------------------------------
ARCH="$(uname -m)"
if [ "$ARCH" != "x86_64" ]; then
  warn "This script pins the x86_64 Neovim tarball; detected '$ARCH'."
  warn "Edit NVIM_TARBALL/NVIM_URL for your arch (e.g. nvim-linux-arm64.tar.gz)."
fi

# --- 1. system dependencies --------------------------------------------------
# git/curl          : cloning + downloads
# build-essential   : compiling treesitter parsers (needs a C/C++ compiler)
# unzip/tar         : Mason + tarball extraction
# ripgrep, fd-find  : Telescope live-grep / find files
# nodejs, npm       : pyright language server runtime
# python3-venv/pip  : debugpy venv, python tooling
# clang, lldb       : C/C++ LSP + native debugging (codelldb)
info "Installing system dependencies via apt..."
export DEBIAN_FRONTEND=noninteractive
$SUDO apt-get update -y
$SUDO apt-get install -y \
  git curl wget ca-certificates \
  build-essential \
  unzip tar gzip \
  ripgrep fd-find \
  nodejs npm \
  python3 python3-venv python3-pip \
  clang lldb

# fd-find installs the binary as `fdfind` on Debian/Ubuntu; expose it as `fd`.
if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
  $SUDO ln -sf "$(command -v fdfind)" /usr/local/bin/fd
fi

# --- 2. Rust toolchain (rust-analyzer via Mason is prebuilt, but rust.vim's ---
#        rustfmt-on-save and building projects need cargo/rustfmt) -------------
if ! command -v cargo >/dev/null 2>&1; then
  info "Installing Rust toolchain (rustup)..."
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --profile default
  # shellcheck disable=SC1091
  . "${HOME}/.cargo/env"
else
  info "Rust toolchain already present ($(cargo --version))."
fi

# --- 3. Neovim ${NVIM_VERSION} ------------------------------------------------
if [ -x "$NVIM_BIN" ] && "$NVIM_BIN" --version | head -1 | grep -q "${NVIM_VERSION#v}"; then
  info "Neovim ${NVIM_VERSION} already installed at ${NVIM_BIN}."
else
  info "Installing Neovim ${NVIM_VERSION} to ${NVIM_OPT}..."
  tmp="$(mktemp -d)"
  curl -fL "$NVIM_URL" -o "${tmp}/${NVIM_TARBALL}"
  $SUDO rm -rf "$NVIM_OPT"
  $SUDO tar -C /opt -xzf "${tmp}/${NVIM_TARBALL}"
  rm -rf "$tmp"
fi
# Put nvim on PATH system-wide.
$SUDO ln -sf "$NVIM_BIN" /usr/local/bin/nvim
info "nvim -> $(command -v nvim) ($("$NVIM_BIN" --version | head -1))"

# --- 4. deploy the config ----------------------------------------------------
if [ -e "$CONFIG_DST" ] && [ ! -L "$CONFIG_DST" ]; then
  backup="${CONFIG_DST}.backup.$(date +%Y%m%d%H%M%S 2>/dev/null || echo old)"
  warn "Existing ${CONFIG_DST} found; moving it to ${backup}"
  mv "$CONFIG_DST" "$backup"
fi
info "Deploying config to ${CONFIG_DST}..."
rm -rf "$CONFIG_DST"
mkdir -p "$(dirname "$CONFIG_DST")"
cp -r "$CONFIG_SRC" "$CONFIG_DST"

# --- 5. bootstrap plugins + tools (headless) ---------------------------------
# First launch bootstraps lazy.nvim and syncs plugins to the pinned lock file.
info "Syncing plugins (lazy.nvim)... this may take a minute on first run."
nvim --headless "+Lazy! sync" +qa || warn "Lazy sync returned non-zero (often fine on first bootstrap)."

# NvChad exposes :MasonInstallAll to install everything in mason ensure_installed.
info "Installing LSP/DAP/formatter tools (Mason)..."
nvim --headless "+MasonInstallAll" +qa || warn "MasonInstallAll returned non-zero; run :Mason inside nvim to inspect."

# Install a few core treesitter parsers so highlighting works out of the box.
info "Installing core treesitter parsers..."
nvim --headless "+TSInstallSync! lua vim vimdoc python cpp c rust bash json yaml markdown markdown_inline" +qa \
  || warn "TSInstall returned non-zero; run :TSInstall <lang> inside nvim as needed."

# --- 6. PATH hint ------------------------------------------------------------
if ! grep -qs '/usr/local/bin/nvim' "${HOME}/.bashrc" 2>/dev/null \
   && ! command -v nvim >/dev/null 2>&1; then
  {
    echo ''
    echo '# Neovim (installed by neovim_setup/install.sh)'
    echo 'export PATH="$PATH:/opt/nvim-linux64/bin"'
  } >> "${HOME}/.bashrc"
  warn "Added Neovim to PATH in ~/.bashrc — open a new shell or 'source ~/.bashrc'."
fi

info "Done. Launch with:  nvim"
info "Inside nvim, verify with:  :checkhealth   :Lazy   :Mason"
