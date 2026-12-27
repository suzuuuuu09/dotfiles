---@module "lazy"
---@type LazyPluginSpec
return {
	"wakatime/vim-wakatime",
	cond = not vim.env.NVIMX_CHECK,
	event = { "BufReadPre", "BufNewFile" },
}
