return {
	-- Main LSP Configuration
	"neovim/nvim-lspconfig",
	dependencies = {
		-- Automatically install LSPs and related tools to stdpath for Neovim
		-- Mason must be loaded before its dependents so we need to set it up here.
		-- NOTE: `opts = {}` is the same as calling `require('mason').setup({})`
		{
			"mason-org/mason.nvim",
			opts = {
				PATH = "append",
			},
		},
		"mason-org/mason-lspconfig.nvim",
		"WhoIsSethDaniel/mason-tool-installer.nvim",
		"nvim-telescope/telescope.nvim",
		-- Useful status updates for LSP.
		{ "j-hui/fidget.nvim", opts = {} },

		-- Allows extra capabilities provided by blink.cmp
		"saghen/blink.cmp",
		{
			-- `lazydev` configures Lua LSP for your Neovim config, runtime and plugins
			-- used for completion, annotations and signatures of Neovim apis
			"folke/lazydev.nvim",
			ft = "lua",
			opts = {
				library = {
					-- Load luvit types when the `vim.uv` word is found
					{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
				},
			},
		},
	},
	config = function()
		local project = require("lib.project")

		local function smart_path_display(_, path)
			local sep = "/"
			local parts = vim.split(path, sep, { plain = true })
			if parts[1] == "" then
				table.remove(parts, 1)
			end
			if #parts <= 3 then
				return path
			end
			local filename = parts[#parts]
			local dirs = { unpack(parts, 1, #parts - 1) }
			local max_w = 20

			-- first/…/second-to-last/last/filename
			local d = dirs[1] .. "/…/" .. dirs[#dirs - 1] .. "/" .. dirs[#dirs] .. "/" .. filename
			if #d <= max_w then
				return d
			end
			-- shorten first dir to 2 chars
			d = dirs[1]:sub(1, 2) .. "/…/" .. dirs[#dirs - 1] .. "/" .. dirs[#dirs] .. "/" .. filename
			if #d <= max_w then
				return d
			end
			-- also shorten second-to-last dir
			d = dirs[1]:sub(1, 2) .. "/…/" .. dirs[#dirs - 1]:sub(1, 2) .. "/" .. dirs[#dirs] .. "/" .. filename
			if #d <= max_w then
				return d
			end
			-- parent/filename only
			d = dirs[#dirs] .. "/" .. filename
			if #d <= max_w then
				return d
			end
			-- filename only
			return filename
		end

		local symbol_picker_opts = {
			path_display = smart_path_display,
			fname_width = 30,
			symbol_width = 30,
		}

		--  This function gets run when an LSP attaches to a particular buffer.
		vim.api.nvim_create_autocmd("LspAttach", {
			group = vim.api.nvim_create_augroup("kickstart-lsp-attach", { clear = true }),
			callback = function(event)
				local map = function(keys, func, desc, mode)
					mode = mode or "n"
					vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = "LSP: " .. desc })
				end

				map("grn", vim.lsp.buf.rename, "[R]e[n]ame")
				map("gra", vim.lsp.buf.code_action, "[G]oto Code [A]ction", { "n", "x" })
				map("grr", function()
					require("telescope.builtin").lsp_references(symbol_picker_opts)
				end, "[G]oto [R]eferences")
				map("gri", require("telescope.builtin").lsp_implementations, "[G]oto [I]mplementation")
				map("grd", require("telescope.builtin").lsp_definitions, "[G]oto [D]efinition")

				--  Jump to the definition of the word's under the cursor *type*, not where it was *defined*.
				map("grt", require("telescope.builtin").lsp_type_definitions, "[G]oto [T]ype Definition")
				--  In C this would take you to the header.
				map("grD", vim.lsp.buf.declaration, "[G]oto [D]eclaration")

				map("gd", function()
					require("telescope.builtin").lsp_document_symbols(symbol_picker_opts)
				end, "Open Document Symbols")
				map("gs", function()
					require("telescope.builtin").lsp_dynamic_workspace_symbols(symbol_picker_opts)
				end, "Open Workspace Symbols")

				map("gco", require("telescope.builtin").lsp_outgoing_calls, "[G]oto [C]alls [O]utgoing")
				map("gci", require("telescope.builtin").lsp_incoming_calls, "[G]oto [C]alls [I]utgoing ")

				-- jdtls specific features
				local jdtls = require("jdtls")
				map("gro", jdtls.organize_imports, "LSP jdtls: [O]rganize imports", { "v", "n" })
				map("grv", jdtls.extract_variable, "LSP jdtls: Extract variable", { "v" })
				map("grc", jdtls.extract_constant, "LSP jdtls: Extract constant", { "v" })
				map("grm", function()
					jdtls.extract_method({ visual = true })
				end, "LSP jdtls: Extract method", { "v" })

				-- Turn off the LSP diagnostic messages if it becomes too noisy
				map("<leader>th", function()
					vim.diagnostic.enable(not vim.diagnostic.is_enabled())
				end, "[T]oggle Diagnostic [H]ints")

				map("<leader>tl", function()
					local cur = vim.diagnostic.config().virtual_lines
					vim.diagnostic.config({ virtual_lines = not cur })
				end, "[T]oggle Diagnostic [L]ines")

				map("<leader>tv", function()
					local _, win = vim.diagnostic.open_float()
					if win then
						vim.api.nvim_set_current_win(win)
					end
				end, "[T]oggle [V]erbose Diagnostic for the current line")
			end,
		})

		-- Diagnostic Config
		-- See :help vim.diagnostic.Opts
		vim.diagnostic.config({
			severity_sort = true,
			float = false,
			underline = { severity = vim.diagnostic.severity.ERROR },
			signs = true,
			virtual_lines = false,
			virtual_text = false,
		})

		-- LSP servers and clients are able to communicate to each other what features they support.
		--  By default, Neovim doesn't support everything that is in the LSP specification.
		--  When you add blink.cmp, luasnip, etc. Neovim now has *more* capabilities.
		--  So, we create new capabilities with blink.cmp, and then broadcast that to the servers.
		local capabilities = require("blink.cmp").get_lsp_capabilities()

		-- Enable the following language servers
		local servers = {
			pyright = {
				cmd = { "pyright-langserver", "--stdio" },
				filetypes = { "python" },
				root_dir = project.make_root_dir({
					{ ".conda", ".venv" },
					{ "pyproject.toml", "setup.py", "pyrightconfig.json" },
					".git",
				}),
				-- root_markers controls where Neovim sets the root directory for the LSP server, but it has nothing to do with which Python environment Pyright uses.
				-- Pyright auto-discovers a venv only if it's named .venv (or venv) in the workspace root. The name .conda is not in Pyright's built-in search list.
				-- on_init rewires pyright to use a conda env at a custom location.
				on_init = function(client)
					local root = client.root_dir
					if not root then
						return
					end
					for _, name in ipairs({ ".conda", ".venv", "venv" }) do
						local python = root .. "/" .. name .. "/bin/python"
						if vim.uv.fs_stat(python) then
							client.settings = vim.tbl_deep_extend("force", client.settings, {
								python = { pythonPath = python },
							})
							return
						end
					end
				end,
				settings = {
					python = {
						analysis = {
							autoSearchPaths = true,
							useLibraryCodeForTypes = true,
							diagnosticMode = "openFilesOnly",
						},
					},
				},
			},
			rust_analyzer = {
				root_dir = project.make_root_dir({ "Cargo.toml", ".git" }),
			},
			lua_ls = {
				-- cmd = { ... },
				-- filetypes = { ... },
				-- capabilities = {},
				settings = {
					Lua = {
						completion = {
							callSnippet = "Replace",
						},
						-- You can toggle below to ignore Lua_LS's noisy `missing-fields` warnings
						-- diagnostics = { disable = { 'missing-fields' } },
					},
				},
			},
		}

		-- Override terraform-ls filetypes to suppress unknown filetype warning
		-- Exclude non-file URIs (e.g. diffview://) to prevent terraform-ls panics
		vim.lsp.config("terraformls", {
			filetypes = { "terraform" },
			root_dir = function(bufnr, on_dir)
				local bufname = vim.api.nvim_buf_get_name(bufnr)
				if not bufname:match("^/") and not bufname:match("^file://") then
					return
				end
				on_dir(vim.fs.root(bufnr, { ".terraform", ".tfstate", "main.tf" }, ".git") or vim.fn.getcwd())
			end,
			capabilities = {
				textDocument = {
					codeLens = vim.NIL,
				},
			},
		})

		-- Configure wdl-lsp (not in Mason/nvim-lspconfig; requires `pip install wdl-lsp`)
		vim.lsp.config("wdl_lsp", {
			cmd = { "wdl-lsp" },
			filetypes = { "wdl" },
			root_markers = { ".git" },
			capabilities = capabilities,
		})
		vim.lsp.enable("wdl_lsp")

		-- Enable bash-language-server
		vim.lsp.enable("bashls")

		-- Configure jdtls via vim.lsp.config (required for automatic_enable)
		local jdk21 = vim.fn.system("/usr/libexec/java_home -v 21 2>/dev/null"):gsub("%s+$", "")
		if jdk21 ~= "" then
			local runtimes = {}
			local jdk_specs = {
				{ version = "1.8", name = "JavaSE-1.8" },
				{ version = "11", name = "JavaSE-11" },
				{ version = "21", name = "JavaSE-21", default = true },
			}
			for _, spec in ipairs(jdk_specs) do
				local path =
					vim.fn.system("/usr/libexec/java_home -v " .. spec.version .. " 2>/dev/null"):gsub("%s+$", "")
				if path ~= "" and vim.fn.isdirectory(path) == 1 then
					table.insert(runtimes, {
						name = spec.name,
						path = path,
						default = spec.default or false,
					})
				end
			end
			local lombok_jar = vim.fn.stdpath("data") .. "/mason/packages/jdtls/lombok.jar"

			local bundles = {}
			local java_debug_jar = vim.fn.glob(
				vim.fn.stdpath("data")
					.. "/mason/packages/java-debug-adapter/extension/server/com.microsoft.java.debug.plugin-*.jar",
				true
			)
			if java_debug_jar ~= "" then
				table.insert(bundles, java_debug_jar)
			end
			vim.list_extend(
				bundles,
				vim.split(
					vim.fn.glob(vim.fn.stdpath("data") .. "/mason/packages/java-test/extension/server/*.jar", true),
					"\n"
				)
			)

			vim.lsp.config("jdtls", {
				root_dir = project.make_root_dir({
					{ "mvnw", "gradlew" },
					{ "pom.xml", "build.gradle", "build.gradle.kts" },
					".git",
				}),
				-- One workspace (-data) per project root; mason's wrapper otherwise keys it by cwd,
				-- so every jdtls instance in a monorepo would share the same workspace.
				cmd = function(dispatchers, config)
					local data_dir = vim.fn.stdpath("cache")
						.. "/jdtls/"
						.. vim.fn.sha256(config.root_dir or vim.fn.getcwd())
					return vim.lsp.rpc.start({
						"jdtls",
						"--java-executable",
						jdk21 .. "/bin/java",
						"--jvm-arg=-javaagent:" .. lombok_jar,
						"-data",
						data_dir,
					}, dispatchers, {
						cwd = config.cmd_cwd,
						env = config.cmd_env,
						detached = config.detached,
					})
				end,
				-- Resolve the eclipse formatter per project root: nearest parent containing .ci/eclipse-formatter.xml.
				on_init = function(client)
					local root = client.root_dir
					if not root then
						return
					end
					local formatter_root = vim.fs.root(root, function(_, path)
						return vim.uv.fs_stat(path .. "/.ci/eclipse-formatter.xml") ~= nil
					end)
					if not formatter_root then
						return
					end
					client.settings = vim.tbl_deep_extend("force", client.settings, {
						java = { format = { settings = { url = formatter_root .. "/.ci/eclipse-formatter.xml" } } },
					})
					client:notify("workspace/didChangeConfiguration", { settings = client.settings })
				end,
				init_options = {
					bundles = bundles,
				},
				settings = {
					java = {
						configuration = {
							runtimes = runtimes,
						},
						sources = {
							organizeImports = {
								starThreshold = 9999,
								staticStarThreshold = 9999,
							},
						},
						completion = {
							favoriteStaticMembers = {
								"org.hamcrest.MatcherAssert.assertThat",
								"org.hamcrest.Matchers.*",
								"org.hamcrest.CoreMatchers.*",
								"org.junit.jupiter.api.Assertions.*",
								"java.util.Objects.requireNonNull",
								"java.util.Objects.requireNonNullElse",
								"org.mockito.Mockito.*",
							},
							filteredTypes = {
								"com.sun.*",
								"io.micrometer.shaded.*",
								"java.awt.*",
								"jdk.*",
								"sun.*",
							},
						},
						signatureHelp = { enabled = true },
					},
				},
			})

			vim.api.nvim_create_autocmd("LspAttach", {
				callback = function(args)
					local client = vim.lsp.get_client_by_id(args.data.client_id)
					if client and client.name == "jdtls" then
						require("jdtls").setup_dap()
					end
				end,
			})
		end

		-- Ensure the servers and tools above are installed
		local ensure_installed = vim.tbl_keys(servers or {})
		vim.list_extend(ensure_installed, { "java-debug-adapter", "java-test", "codelldb" })
		require("mason-tool-installer").setup({ ensure_installed = ensure_installed })

		-- Set up servers via vim.lsp.config (nvim 0.11+)
		for server_name, server in pairs(servers) do
			server.capabilities = vim.tbl_deep_extend("force", {}, capabilities, server.capabilities or {})
			vim.lsp.config(server_name, server)
		end
		vim.lsp.enable(vim.tbl_keys(servers))

		require("mason-lspconfig").setup({
			ensure_installed = {},
			automatic_enable = true,
			automatic_installation = false,
		})
	end,
}
