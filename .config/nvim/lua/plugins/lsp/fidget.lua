return {
	"j-hui/fidget.nvim",
	event = "BufReadPre",
	opts = {
		integration = {
			["nvim-tree"] = {
				enable = true,
			},
		},
	},
}
