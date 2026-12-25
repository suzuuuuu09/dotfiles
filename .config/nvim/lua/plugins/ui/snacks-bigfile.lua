---@module "snacks"
---@class Snacks
return {
	"folke/snacks.nvim",
	---@type snacks.bigfile.Config
	opts = {
		bigfile = {
			enabled = true,
			line_length = 3000, -- バイト数で判定される。日本語は1文字3バイト
		},
	},
}
