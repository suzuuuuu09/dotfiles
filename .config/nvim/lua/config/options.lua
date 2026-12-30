local opt = vim.opt

opt.whichwrap:append("b,s,h,l,<,>,[,],~")

opt.clipboard = "unnamedplus"

opt.number = true
opt.cursorcolumn = true
opt.cursorline = true
opt.guifont = "UDEV Gothic 35NFLG Regular"

opt.wrap = false
opt.scrolloff = 5

opt.shiftwidth = 2
opt.tabstop = 2
opt.autoindent = true
opt.smartindent = true

opt.winblend = 0
opt.pumblend = 0

opt.wildmenu = true
opt.signcolumn = "yes"

opt.fillchars = {
	eob = " ",
	fold = " ",
	foldopen = "",
	foldsep = " ",
	foldclose = "",
}

opt.list = true
opt.listchars = { tab = "▸ ", trail = "·", extends = "»", precedes = "«", nbsp = "␣" }

opt.foldcolumn = "1"
opt.foldlevel = 99
opt.foldlevelstart = 99
opt.foldenable = true
opt.winborder = "rounded"

vim.o.shell = "fish"
vim.o.shellcmdflag = "-c"
vim.o.shellredir = "> %s 2>&1"
