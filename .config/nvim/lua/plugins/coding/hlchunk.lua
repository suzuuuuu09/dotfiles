--- @module "lazy"
---@type LazyPluginSpec
return {
	"shellRaining/hlchunk.nvim",
	event = "UIEnter",
	dependencies = { "nvim-treesitter/nvim-treesitter" },
	---@module "hlchunk"
	-- nvimx-lockはプラグインなしでspecを評価するため、先頭でrequireするとlockから漏れる
	opts = function()
		local p = require("nord.colors").palette

		return {
			chunk = {
				enable = true,
				use_treesitter = true,
				style = p.frost.polar_water,
			},
			indent = {
				enable = true,
				chars = { "│", "¦", "┆", "┊" },
			},
			blank = {
				enable = false,
			},
		}
	end,
}
