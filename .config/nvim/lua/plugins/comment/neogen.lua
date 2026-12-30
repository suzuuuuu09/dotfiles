---@module "lazy"
---@type LazyPluginSpec
return {
	"danymat/neogen",
	cmd = "Neogen",
	dependencies = "nvim-treesitter/nvim-treesitter",
	---@module "neogen"
	opts = {
		enabled = true,
		snippet_engine = "luasnip",
		input_after_comment = true,

		placeholders_text = {
			["description"] = "TODO: Description",
			["parameter"] = "TODO: Parameter",
			["type"] = "TODO: Type",
			["return"] = "TODO: Return",
		},
	},
}
