return {
	"mfussenegger/nvim-lint",
	ft = { "c", "cpp" },
	config = function()
		local lint = require("lint")
		lint.linters_by_ft = {
			c = { "cpplint" },
			cpp = { "cpplint" },
		}

		local group = vim.api.nvim_create_augroup("NvimLintCpp", { clear = true })
		vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
			group = group,
			callback = function(args)
				local ft = vim.bo[args.buf].filetype
				if ft == "c" or ft == "cpp" then
					lint.try_lint()
				end
			end,
		})

		lint.try_lint()
	end,
}
