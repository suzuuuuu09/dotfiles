---@module "lazy"
---@type LazyPluginSpec
return {
	"keaising/im-select.nvim",
	-- enabledやcondで無効にするとLinuxで生成したnvimx-lockから漏れ、macOSで使えなくなる
	lazy = vim.fn.executable("macism") == 0,
	config = function()
		require("im_select").setup({
			default_im_select = "net.mtgto.inputmethod.macSKK.ascii",
			set_previous_events = { "InsertEnter" },
			set_default_events = { "VimEnter", "FocusGained", "InsertLeave", "CmdlineLeave" },
			default_command = "macism",
			set_previous_im_on_default = true,
			async_switch_im = false,
		})
	end,
}
