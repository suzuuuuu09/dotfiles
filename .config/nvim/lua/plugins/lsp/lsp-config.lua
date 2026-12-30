local lsp_servers = {
	"bashls",
	"biome",
	"clangd",
	"cssls",
	"fish_lsp",
	"html",
	"jsonls",
	"lua_ls",
	"nixd",
	"ty",
	"ruff",
	"svelte",
	"taplo",
	"tailwindcss",
	"typos_lsp",
	"jdtls",
	-- NOTE: typescript-tools.nvimを使うため、ts_lsは含めない
}

---@module "lazy"
---@type LazyPluginSpec[]
return {
	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		config = function()
			vim.lsp.config("*", {
				capabilities = require("blink.cmp").get_lsp_capabilities(),
			})

			local custom_on_attach = function(client, bufnr)
				if client.name == "nixd" and client:supports_method("textDocument/inlayHint") then
					vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
				end

				local status, conform = pcall(require, "conform")
				if status then
					local formatters = conform.list_formatters(bufnr)
					if #formatters > 0 then
						client.server_capabilities.documentFormattingProvider = false
					end
				end
			end

			for _, server in ipairs(lsp_servers) do
				local config = {
					on_attach = custom_on_attach,
				}

				vim.lsp.config(server, config)
				vim.lsp.enable(server)
			end
		end,
	},
}
