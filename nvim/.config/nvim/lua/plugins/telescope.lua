return {
	"nvim-telescope/telescope.nvim",
	dependencies = {
		"nvim-lua/plenary.nvim",
		{
			"nvim-telescope/telescope-fzf-native.nvim",
			build = "make",
			cond = function()
				return vim.fn.executable("make") == 1
			end,
		},
		{ "nvim-telescope/telescope-ui-select.nvim" },
		{ "nvim-telescope/telescope-dap.nvim" },
		{
			"nvim-tree/nvim-web-devicons",
			enabled = vim.g.have_nerd_font,
		},
		{
			"folke/todo-comments.nvim",
			event = "VimEnter",
			dependencies = { "nvim-lua/plenary.nvim" },
			opts = { signs = false },
		},
		{
			"nvim-telescope/telescope-live-grep-args.nvim",
			-- This will not install any breaking changes.
			-- For major updates, this must be adjusted manually.
			version = "^1.1.0",
		},
	},
	config = function()
		local lga_actions = require("telescope-live-grep-args.actions")
		require("telescope").setup({
			-- You can put your default mappings / updates / etc. in here
			-- All the info you're looking for is in `:help telescope.setup()`

			pickers = {
				find_files = {
					hidden = true,
				},
			},

			defaults = {
				path_display = { shorten = { len = 2, exclude = { 1, -1, -2, -3 } } },
				-- path_display = { "filename_first" },
				-- path_display = { "smart" },
				dynamic_preview_title = true,
				sorting_strategy = "ascending",
				layout_strategy = "horizontal",
				layout_config = {
					prompt_position = "top",
				},

				-- Any pattern also hides LSP results in these folders.
				-- Better to keep it short here and let rg and fzf handle ignores in their own configs
				file_ignore_patterns = { "%.git/" },

				-- Needed by live_grep_args
				vimgrep_arguments = {
					-- Defaults
					-- all required except `--smart-case`
					"rg",
					"--color=never",
					"--no-heading",
					"--with-filename",
					"--line-number",
					"--column",
					"--smart-case",

					-- additional options
					"--hidden",
				},
			},
			extensions = {
				["ui-select"] = {
					require("telescope.themes").get_dropdown(),
				},
				live_grep_args = {
					auto_quoting = true, -- enable/disable auto-quoting
					-- define mappings, e.g.
					mappings = { -- extend mappings
						i = {
							-- More information about ripgrep flags:
							-- https://github.com/BurntSushi/ripgrep/blob/master/GUIDE.md
							["<C-k>"] = lga_actions.quote_prompt(),
							-- Case-insensitive glob. Later globs override previous ones.
							-- Examples: --glob **/plugin/**/*.lua, --glob !*.toml
							["<C-g>"] = lga_actions.quote_prompt({ postfix = " --iglob " }),
							["<C-t>"] = lga_actions.quote_prompt({ postfix = " --type " }), -- Type aliases are used (see rg --type-list). The "all" type is used to cover all available types.
							["<C-i>"] = lga_actions.quote_prompt({ postfix = " --no-ignore" }),
							-- freeze the current list and start a fuzzy search in the frozen list
							["<C-space>"] = lga_actions.to_fuzzy_refine,
						},
					},
				},
				dap = {},
			},
		})
		-- Enable Telescope extensions if they are installed
		pcall(require("telescope").load_extension, "fzf")
		pcall(require("telescope").load_extension, "ui-select")
		pcall(require("telescope").load_extension, "live_grep_args")
		pcall(require("telescope").load_extension, "dap")
		pcall(require("telescope").load_extension, "yank_history")

		-- See `:help telescope.builtin`
		local builtin = require("telescope.builtin")
		local live_grep_args = require("telescope").extensions.live_grep_args
		local live_grep_args_shortcuts = require("telescope-live-grep-args.shortcuts")
		vim.keymap.set("n", "<leader>sh", builtin.help_tags, { desc = "[S]earch [H]elp" })
		vim.keymap.set("n", "<leader>sk", builtin.keymaps, { desc = "[S]earch [K]eymaps" })
		vim.keymap.set("n", "<leader>si", builtin.builtin, { desc = "[S]earch bu[I]lt-in Telescope" })
		vim.keymap.set(
			"n",
			"<leader>sw",
			live_grep_args_shortcuts.grep_word_under_cursor,
			{ desc = "[S]earch current [W]ord" }
		)
		vim.keymap.set(
			"v",
			"<leader>sw",
			live_grep_args_shortcuts.grep_visual_selection,
			{ desc = "[S]earch current [W]ord (visual selection)" }
		)
		vim.keymap.set("n", "<leader><leader>", live_grep_args.live_grep_args, { desc = "[ ] Search by live grep" })
		vim.keymap.set("n", "<leader>sf", builtin.find_files, { desc = "[S]earch [F]iles" })

		-- Yank History (see yanky.lua)
		local yank_history = require("telescope").extensions.yank_history
		vim.keymap.set("n", "<leader>sy", yank_history.yank_history, { desc = "[S]earch [Y]ank History " })

		-- Git searches
		vim.keymap.set("n", "<leader>sgf", builtin.git_files, { desc = "[S]earch [G]it [F]iles" })
		vim.keymap.set("n", "<leader>sgs", builtin.git_status, { desc = "[S]earch [G]it [S]tatus" })
		vim.keymap.set("n", "<leader>sgc", builtin.git_commits, { desc = "[S]earch [G]it [C]ommits" })
		vim.keymap.set("n", "<leader>sgb", builtin.git_branches, { desc = "[S]earch [G]it [B]ranches" })
		vim.keymap.set(
			"n",
			"<leader>sgu",
			builtin.git_bcommits,
			{ desc = "[S]earch [G]it commits for current b[U]ffer" }
		)
		vim.keymap.set(
			"v",
			"<leader>sgu",
			builtin.git_bcommits_range,
			{ desc = "[S]earch [G]it commits for current line selection in current b[U]ffer" }
		)

		-- LSP symbols
		vim.keymap.set("n", "<leader>sc", function()
			builtin.lsp_dynamic_workspace_symbols({ symbols = { "class" } })
		end, { desc = "[S]earch [C]lasses (workspace)" })

		vim.keymap.set("n", "<leader>sm", function()
			builtin.lsp_dynamic_workspace_symbols({ symbols = { "method", "function" } })
		end, { desc = "[S]earch [M]ethods (workspace)" })

		-- Diagnostics and notifications
		vim.keymap.set("n", "<leader>sq", builtin.diagnostics, { desc = "[S]earch diagnostics ([Q]uickfix)" })
		vim.keymap.set("n", "<leader>st", "<Cmd>Telescope notify<CR>", { desc = "[S]earch no[T]ification messages" })

		-- Resume and misc
		vim.keymap.set("n", "<leader>s.", builtin.resume, { desc = "[S]earch resume ('.' for repeat)" })
		vim.keymap.set("n", "<leader>sb", builtin.buffers, { desc = "[S]earch existing [B]uffers" })

		vim.keymap.set("n", "<leader>/", function()
			-- You can pass additional configuration to Telescope to change the theme, layout, etc.
			builtin.current_buffer_fuzzy_find(require("telescope.themes").get_dropdown({
				winblend = 10,
				previewer = false,
			}))
		end, { desc = "[/] Fuzzily search in current buffer" })

		vim.keymap.set("n", "<leader>sd", function()
			builtin.find_files({
				find_command = { "fd", "--type", "directory", "--hidden", "--exclude", ".git" },
				prompt_title = "Find Directory",
				attach_mappings = function(_, map)
					local actions = require("telescope.actions")
					local action_state = require("telescope.actions.state")
					actions.select_default:replace(function(prompt_bufnr)
						local entry = action_state.get_selected_entry(prompt_bufnr)
						actions.close(prompt_bufnr)
						require("oil").open(entry.path)
					end)
					return true
				end,
			})
		end, { desc = "[S]earch [D]irectory and open in Oil" })

		vim.keymap.set("n", "<leader>sD", function()
			builtin.find_files({
				find_command = { "fd", "--type", "directory", "--hidden" },
				cwd = vim.env.HOME,
				prompt_title = "Find Directory (Home)",
				attach_mappings = function(_, map)
					local actions = require("telescope.actions")
					local action_state = require("telescope.actions.state")
					actions.select_default:replace(function(prompt_bufnr)
						local entry = action_state.get_selected_entry(prompt_bufnr)
						actions.close(prompt_bufnr)
						require("oil").open(entry.path)
					end)
					return true
				end,
			})
		end, { desc = "[S]earch [D]irectory on disk and open in Oil" })
	end,
}
