return {
	"folke/trouble.nvim",
	cmd = "Trouble",
	---@class trouble.Config
	opts = {
		modes = {
			lsp = {
				win = {
					type = "split",
					relative = "win",
					position = "right",
					size = 0.3,
				},
			},
		},
	},
	keys = {
		{
			"<leader>xq",
			"<CMD>Trouble quickfix<CR>",
			desc = "Open Quickfix",
		},
		{
			"<leader>xl",
			"<CMD>Trouble loclist<CR>",
			desc = "Open Location List",
		},
	},
}
