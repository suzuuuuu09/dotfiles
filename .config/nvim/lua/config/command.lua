vim.api.nvim_create_user_command("Config", function()
	vim.cmd("edit " .. vim.fn.stdpath("config"))
end, { nargs = 0, desc = "Open Neovim Config" })

vim.api.nvim_create_user_command("ConfigSearch", function()
	require("snacks.picker").files({
		cwd = vim.fn.stdpath("config"),
		prompt_title = "Search Neovim Config",
	})
end, { nargs = 0, desc = "Search Neovim Config" })

vim.api.nvim_create_user_command("BreadcrumbsToggle", function()
	if vim.wo.winbar == "" then
		print("Enabling Breadcrumbs!")
		vim.wo.winbar = nil
		local current_buf = vim.api.nvim_get_current_buf()
		vim.cmd("enew")
		local temp_buf = vim.api.nvim_get_current_buf()
		vim.api.nvim_set_current_buf(current_buf)
		vim.api.nvim_buf_delete(temp_buf, { force = true })
	else
		print("Disabling Breadcrumbs!")
		vim.wo.winbar = ""
	end
end, { nargs = 0, desc = "Toggle Breadcrumbs" })

vim.api.nvim_create_user_command("LspInfo", function()
	vim.cmd("checkhealth vim.lsp")
end, { nargs = 0, desc = "Check LSP Health" })
