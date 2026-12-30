---@module "lazy"
---@type LazyPluginSpec
return {
	"nvim-mini/mini.nvim",
	keys = {
		{ "sa", mode = { "n", "x" } },
		{ "sd" },
		{ "sf" },
		{ "sF" },
		{ "sh" },
		{ "sr" },
	},
	opts = function(_, otps)
		require("mini.surround").setup({
			mappings = {
				add = "sa",
				delete = "sd",
				find = "sf",
				find_left = "sF",
				highlight = "sh",
				replace = "sr",

				suffix_last = "l",
				suffix_next = "n",
			},
		})
	end,
}
