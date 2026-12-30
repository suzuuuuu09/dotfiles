return {
	"folke/todo-comments.nvim",
	cmd = { "TodoTrouble", "TodoTelescope" },
	event = { "BufReadPost", "BufNewFile" },
	opts = {},
	dependencies = { "nvim-lua/plenary.nvim" },
}
