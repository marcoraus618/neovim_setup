local config = require("plugins.configs.lspconfig")
local on_attach = config.on_attach
local capabilities = config.capabilities
local lspconfig = require("lspconfig")
local util = require "lspconfig/util"

local servers = {
  "pyright",
  "ruff",
}

for _, lsp in ipairs(servers) do
  lspconfig[lsp].setup({
    on_attach = on_attach,
    capabilities = capabilities,
    filetypes = {"python"},
  })
end

lspconfig.clangd.setup{
  on_attach = function(client, bufnr)
    client.server_capabilities.signatureHelpProvide = false
    on_attach(client, bufnr)
  end,
  capabilities = {
    offsetEncoding = {"utf-16"},
  },
  filetypes = {"cpp"},
}
local rt = require("rust-tools")

rt.setup({
  server = {
    settings = {
      ["rust-analyzer"] = {
        lens = { enable = true },
        -- or more specifically:
        -- checkOnSave = {
        --   command = "clippy",
        -- },
        -- lens = {
        --   enable = true,
        -- },
      },
    },
  },
  -- other rust-tools settings ...
})
-- lspconfig.rust_analyzer.setup(
--   {
--     on_attach = on_attach,
--     capabilities = capabilities,
--     filetypes = {"rust"},
--     root_dir = util.root_pattern("Cargo.toml"),
--     settings = {
--       ["rust-analyzer"] = {
--           cargo = {
--           allFeatures = true,
--         },
--       },
--     },
--   }
-- )
--


