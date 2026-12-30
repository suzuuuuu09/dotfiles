return {
	"gbprod/nord.nvim",
	lazy = false,
	priority = 1000,
	config = function()
		require("nord").setup({
			transparent = true,
			on_highlights = function(hl, p)
				hl.LineNr = { fg = p.polar_night.brightest }
				hl["@property.json"] = { fg = p.frost.polar_water }
				hl["@punctuation.bracket.json"] = { fg = p.frost.ice }

				hl.DiagnosticError = { fg = p.aurora.red }
				hl.DiagnosticWarn = { fg = p.aurora.yellow }
				hl.DiagnosticInfo = { fg = p.frost.ice }
				hl.DiagnosticHint = { fg = p.frost.artic_water }

				hl.NormalFloat = { bg = "NONE" }
				hl.FloatBorder = { fg = p.polar_night.brightest, bg = "NONE" }

				hl.PackageInfoOutdatedVersion = {
					fg = p.aurora.orange,
					ctermfg = 173,
					bg = "NONE",
					ctermbg = "NONE",
				}
				hl.PackageInfoUpToDateVersion = {
					fg = p.polar_night.origin,
					ctermfg = 237,
					bg = "NONE",
					ctermbg = "NONE",
				}
				hl.PackageInfoInErrorVersion = { fg = p.aurora.red }
			end,
		})
		vim.cmd.colorscheme("nord")
	end,
}
