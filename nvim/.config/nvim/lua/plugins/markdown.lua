return {
	{
		"MeanderingProgrammer/render-markdown.nvim",
		dependencies = {
			"nvim-treesitter/nvim-treesitter",
			"echasnovski/mini.icons",
		},
		ft = { "markdown", "Avante", "copilot-chat", "opencode_output" },
		config = function()
			---@module 'render-markdown'
			---@type render.md.UserConfig
			local opts = {
				completions = { lsp = { enabled = true } },
				latex = { enabled = false },
				-- Keep rendering in insert mode too; anti_conceal reveals raw text on the cursor line
				render_modes = { "n", "c", "t", "i" },
				anti_conceal = { enabled = true },
				checkbox = {
					unchecked = { icon = "☐ " },
					checked = { icon = "☑ " },
				},
				file_types = { "markdown", "opencode_output" },
				-- completions = { blink = { enabled = true } },
			}

			require("render-markdown").setup(opts)
		end,
	},
}
