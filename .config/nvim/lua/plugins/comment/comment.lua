return {
	"numToStr/Comment.nvim",
	dependencies = {
		"folke/ts-comments.nvim",
		"nvim-treesitter/nvim-treesitter",
	},
	event = { "BufReadPre", "BufNewFile" },
	opts = {},
}
