---@module "lazy"
---@type LazyPluginSpec
return {
	"folke/sidekick.nvim",
	event = "VeryLazy",
	keys = {
		{
			"<Tab>",
			function()
				if require("sidekick").nes_jump_or_apply() then
					return ""
				else
					return "<Tab>"
				end
			end,
			expr = true,
			desc = "Next Edit Suggestion",
		},
		{
			"<leader>aa",
			function()
				require("sidekick.cli").toggle()
			end,
			desc = "Sidekick Toggle",
		},
		{
			"<leader>as",
			function()
				require("sidekick.cli").select()
			end,
			desc = "Select AI CLI",
		},
		{
			"<leader>af",
			function()
				require("sidekick.cli").send({ msg = "{file}" })
			end,
			desc = "Send File to AI",
		},
		{
			"<leader>av",
			function()
				require("sidekick.cli").send({ msg = "{selection}" })
			end,
			mode = "x",
			desc = "Send Selection to AI",
		},
		{
			"<leader>ap",
			function()
				require("sidekick.cli").prompt()
			end,
			desc = "Select AI Prompt",
		},
	},
}
