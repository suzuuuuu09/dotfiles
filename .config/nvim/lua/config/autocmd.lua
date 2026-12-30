vim.api.nvim_create_autocmd("LspAttach", {
	callback = function(args)
		local bufnr = args.buf
		local opts = { buffer = bufnr, silent = true }

		vim.keymap.set("n", "gd", vim.lsp.buf.definition, vim.tbl_extend("force", opts, { desc = "Go to definition" }))

		vim.keymap.set(
			"n",
			"gD",
			vim.lsp.buf.declaration,
			vim.tbl_extend("force", opts, { desc = "Go to declaration" })
		)

		vim.keymap.set(
			"n",
			"gi",
			vim.lsp.buf.implementation,
			vim.tbl_extend("force", opts, { desc = "Go to implementation" })
		)

		vim.keymap.set("n", "gr", vim.lsp.buf.references, vim.tbl_extend("force", opts, { desc = "Show references" }))

		vim.keymap.set(
			{ "n", "v" },
			"<leader>la",
			require("tiny-code-action").code_action,
			vim.tbl_extend("force", opts, { desc = "Code action" })
		)

		vim.keymap.set("n", "<leader>lr", vim.lsp.buf.rename, vim.tbl_extend("force", opts, { desc = "Rename symbol" }))

		vim.keymap.set("n", "<leader>lf", "<CMD>Format<CR>", vim.tbl_extend("force", opts, { desc = "Format buffer" }))

		vim.keymap.set("n", "[d", function()
			vim.diagnostic.jump({ count = -1, float = true })
		end, vim.tbl_extend("force", opts, { desc = "Previous diagnosti" }))

		vim.keymap.set("n", "]d", function()
			vim.diagnostic.jump({ count = 1, float = true })
		end, vim.tbl_extend("force", opts, { desc = "Next diagnostic" }))

		vim.keymap.set(
			"n",
			"<leader>ld",
			vim.diagnostic.open_float,
			vim.tbl_extend("force", opts, { desc = "Show diagnostic in float" })
		)
	end,
})

vim.api.nvim_create_autocmd("TextYankPost", {
	pattern = "*",
	group = vim.api.nvim_create_augroup("YankHighlight", { clear = true }),
	callback = function()
		vim.highlight.on_yank({ timeout = 200 })
	end,
})

vim.api.nvim_create_autocmd("TermEnter", {
	pattern = "*",
	callback = function()
		local opts = { buffer = 0 }
		local keymap = vim.keymap

		keymap.set("t", [[<C-\>]], [[<C-\><C-n>]], opts)
		keymap.set("t", "<C-h>", [[<C-\><C-n><C-w>h]], opts)
		keymap.set("t", "<C-j>", [[<C-\><C-n><C-w>j]], opts)
		keymap.set("t", "<C-k>", [[<C-\><C-n><C-w>k]], opts)
		keymap.set("t", "<C-l>", [[<C-\><C-n><C-w>l]], opts)
	end,
})

vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold", "CursorHoldI" }, {
	pattern = "*",
	callback = function()
		vim.cmd.checktime()
	end,
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = "*",
	callback = function()
		vim.opt_local.formatoptions:remove({
			"c",
			"r",
			"o",
		})
	end,
})

if vim.fn.executable("macism") == 1 then
	vim.api.nvim_create_autocmd("FocusGained", {
		callback = function()
			vim.defer_fn(function()
				vim.system({ "macism", "net.mtgto.inputmethod.macSKK.ascii" })
			end, 300)
		end,
	})
end
