return {
	"Bekaboo/dropbar.nvim",
	event = "VeryLazy",
	dependencies = { "nvim-tree/nvim-web-devicons" },
	opts = {},
	keys = {
		{
			"g;",
			function()
				require("dropbar.api").pick()
			end,
			desc = "Pick symbols in winbar",
		},
		{
			"<leader>ub",
			function()
				Snacks.toggle
					.new({
						name = "Breadcrumbs",
						get = function()
							return vim.wo.winbar ~= ""
						end,
						set = function()
							vim.cmd("BreadcrumbsToggle")
						end,
					})
					:toggle()
			end,
			desc = "Toggle Breadcrumbs",
		},
	},
}
