# Neovim Setup — Reproducible Config

My Neovim configuration, pinned and self-contained so a fresh machine can be
brought up with a single command. Built on **NvChad v2.0** and tuned for
**Python, C/C++, and Rust** development.

```bash
git clone <this-repo-url> ~/neovim_setup
cd ~/neovim_setup
./install.sh
nvim
```

Tested on **Ubuntu 22.04 (WSL2)**. Should work on any recent Debian/Ubuntu.

---

## What `install.sh` does

1. Installs system dependencies via `apt` (git, curl, `build-essential`,
   ripgrep, fd, Node.js, Python venv/pip, clang/lldb).
2. Installs the **Rust toolchain** (`rustup`) if missing.
3. Installs **Neovim v0.10.3** to `/opt/nvim-linux64` and symlinks it to
   `/usr/local/bin/nvim` (so it's on `PATH`).
4. Copies `nvim/` → `~/.config/nvim` (backing up any existing config).
5. Bootstraps **lazy.nvim** and syncs all plugins to the pinned
   `lazy-lock.json`.
6. Runs **`:MasonInstallAll`** to install LSP servers, formatters, linters, and
   debug adapters.
7. Installs core **treesitter** parsers.

Re-running is safe (idempotent). An existing `~/.config/nvim` is moved to
`~/.config/nvim.backup.<timestamp>`.

---

## System overview

| Item | Value |
|------|-------|
| Editor | Neovim **v0.10.3** (installed to `/opt/nvim-linux64`) |
| Distribution | **NvChad v2.0** starter |
| Plugin manager | **lazy.nvim** (versions pinned in `nvim/lazy-lock.json`) |
| Theme | `catppuccin` |
| Languages | Python, C/C++, Rust |
| OS reference | Ubuntu 22.04 (WSL2), Python 3.10 |

> **Reproducibility note:** plugin commits are pinned in `lazy-lock.json`, so a
> fresh install gets the exact same plugin versions. Run `:Lazy sync` later to
> update, and commit the new lock file.

---

## Plugins (35)

| Category | Plugins |
|----------|---------|
| Manager / core | lazy.nvim, plenary.nvim, base46, ui, nvim-web-devicons |
| LSP | nvim-lspconfig, mason.nvim, mason-nvim-dap.nvim |
| Completion | nvim-cmp, cmp-buffer, cmp-nvim-lsp, cmp-nvim-lua, cmp-path, cmp_luasnip, LuaSnip, friendly-snippets |
| Debugging (DAP) | nvim-dap, nvim-dap-ui, nvim-dap-python, nvim-nio |
| Lint / format | none-ls.nvim, null-ls.nvim |
| Rust | rust-tools.nvim, rust.vim |
| UI / editing | nvim-tree.lua, telescope.nvim, nvim-treesitter, which-key.nvim, gitsigns.nvim, indent-blankline.nvim, nvim-autopairs, nvim-colorizer.lua, nvterm |
| Comments | Comment.nvim, nerdcommenter |

## Mason-managed tools (10)

| Type | Tools |
|------|-------|
| LSP servers | pyright, ruff, clangd, rust-analyzer, lua-language-server |
| Formatters / linters | black, mypy, clang-format |
| Debug adapters | debugpy, codelldb |

Declared in `nvim/lua/custom/plugins.lua` under Mason's `ensure_installed`, so
`:MasonInstallAll` reinstalls them all.

## Language configuration

- **Python** — pyright + ruff LSP; black + mypy via none-ls; debugpy debugging;
  format-on-save.
- **C/C++** — clangd (utf-16 offset encoding); clang-format.
- **Rust** — rust-analyzer via rust-tools; `rustfmt` on save
  (`vim.g.rustfmt_autosave = 1`); inlay lens enabled.

---

## Custom keymaps

`<leader>` is the default NvChad leader (Space).

| Mapping | Action |
|---------|--------|
| `<leader>db` | Toggle DAP breakpoint |
| `<leader>dcr` | Start / continue debugger |
| `<leader>dpr` | DAP Python: test method |

(Plus all default NvChad mappings — press `<leader>` and let which-key guide you.)

---

## Repo layout

```
neovim_setup/
├── README.md          # this file
├── install.sh         # one-shot bootstrap
├── .gitignore         # ignores nvim-generated state
└── nvim/              # the full config → deployed to ~/.config/nvim
    ├── init.lua
    ├── lazy-lock.json # pinned plugin versions (source of truth)
    ├── .stylua.toml
    ├── LICENSE
    └── lua/
        ├── core/      # NvChad framework (unmodified)
        ├── plugins/   # NvChad plugin specs + configs
        └── custom/    # ★ my customizations (LSP, DAP, Rust, mappings, theme)
```

The interesting files are all in **`nvim/lua/custom/`**:

- `chadrc.lua` — theme + points NvChad at my custom plugins/mappings
- `plugins.lua` — extra plugins (DAP, Rust, none-ls) + Mason `ensure_installed`
- `mappings.lua` — DAP keymaps
- `configs/lspconfig.lua` — pyright, ruff, clangd, rust-analyzer setup
- `configs/null-ls.lua` — black, clang-format, mypy
- `configs/rust-tools.lua` — rust-tools server options

---

## Treesitter parsers

The committed config only auto-installs `lua`, `vim`, `vimdoc`. `install.sh`
adds the core dev parsers (python, c, cpp, rust, bash, json, yaml, markdown).
Install more anytime with `:TSInstall <lang>`, or `:TSInstall all` for the full
set.

---

## Updating the setup

```bash
# inside nvim, after :Lazy sync or adding tools:
#   the lock file at ~/.config/nvim/lazy-lock.json changes
cp ~/.config/nvim/lazy-lock.json ~/neovim_setup/nvim/lazy-lock.json
# edit files under ~/neovim_setup/nvim/lua/custom/ to match your changes
git add -A && git commit -m "update: <what changed>" && git push
```

> Tip: to avoid the copy step, you can instead symlink
> `~/.config/nvim` → `~/neovim_setup/nvim` and commit directly from the repo.

---

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| `nvim: command not found` | `source ~/.bashrc` or open a new shell (installer adds it to PATH) |
| Plugins missing | `nvim` → `:Lazy sync` |
| LSP/tools missing | `nvim` → `:MasonInstallAll` (or `:Mason` to inspect) |
| No syntax highlighting | `:TSInstall <lang>` |
| General diagnosis | `:checkhealth` |
| Non-x86_64 machine | edit `NVIM_TARBALL`/`NVIM_URL` in `install.sh` for your arch |
