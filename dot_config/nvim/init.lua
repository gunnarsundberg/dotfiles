vim.o.number = true
vim.o.relativenumber = true
vim.o.wrap = false
vim.o.tabstop = 2
vim.o.shiftwidth = 2
vim.o.swapfile = false
vim.o.cursorcolumn = false
vim.o.ignorecase = true
vim.o.signcolumn = "yes"
vim.o.incsearch = true
vim.o.undofile = true
vim.o.smartindent = true
vim.opt.termguicolors = true

vim.filetype.add({
	extension = {
		h = "c",
	},
})

--
-- plugins
--
vim.pack.add({
	'https://github.com/nvim-treesitter/nvim-treesitter-textobjects',
	'https://github.com/stevearc/oil.nvim',
	'https://github.com/nvim-mini/mini.pick',
	'https://github.com/nvim-mini/mini.extra',
	'https://github.com/nvim-mini/mini.completion',
	'https://github.com/evanphx/jjsigns.nvim',
	'https://github.com/neovim/nvim-lspconfig',
	-- theme
	'https://github.com/vimcolorschemes/olive-crt.nvim'
})

require "mini.pick".setup()
require "mini.extra".setup()
require "mini.completion".setup()
require "oil".setup()
require "jjsigns".setup()

-- treesitter
vim.api.nvim_create_autocmd('FileType', {
	pattern = { 'go', 'rust', 'lua', 'json', 'c', 'cpp' },
	callback = function()
		local ok = pcall(vim.treesitter.start)
		if not ok then
			return
		end
		vim.wo[0][0].foldexpr = 'v:lua.vim.treesitter.foldexpr()'
		vim.wo[0][0].foldmethod = 'expr'
		vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
	end,
})

require("nvim-treesitter-textobjects").setup {
	select = {
		-- Automatically jump forward to textobj, similar to targets.vim
		lookahead = true,
		-- You can choose the select mode (default is charwise 'v')
		--
		-- Can also be a function which gets passed a table with the keys
		-- * query_string: eg '@function.inner'
		-- * method: eg 'v' or 'o'
		-- and should return the mode ('v', 'V', or '<c-v>') or a table
		-- mapping query_strings to modes.
		selection_modes = {
			['@parameter.outer'] = 'v', -- charwise
			['@function.outer'] = 'V', -- linewise
			-- ['@class.outer'] = '<c-v>', -- blockwise
		},
		-- If you set this to `true` (default is `false`) then any textobject is
		-- extended to include preceding or succeeding whitespace. Succeeding
		-- whitespace has priority in order to act similarly to eg the built-in
		-- `ap`.
		--
		-- Can also be a function which gets passed a table with the keys
		-- * query_string: eg '@function.inner'
		-- * selection_mode: eg 'v'
		-- and should return true of false
		include_surrounding_whitespace = false,
	},
}


vim.keymap.set({ "x", "o" }, "am", function()
	require "nvim-treesitter-textobjects.select".select_textobject("@function.outer", "textobjects")
end)
vim.keymap.set({ "x", "o" }, "im", function()
	require "nvim-treesitter-textobjects.select".select_textobject("@function.inner", "textobjects")
end)
vim.keymap.set({ "x", "o" }, "ac", function()
	require "nvim-treesitter-textobjects.select".select_textobject("@class.outer", "textobjects")
end)
vim.keymap.set({ "x", "o" }, "ic", function()
	require "nvim-treesitter-textobjects.select".select_textobject("@class.inner", "textobjects")
end)
-- You can also use captures from other query groups like `locals.scm`
vim.keymap.set({ "x", "o" }, "as", function()
	require "nvim-treesitter-textobjects.select".select_textobject("@local.scope", "locals")
end)

--
-- vibes
--
vim.cmd("colorscheme olive-crt")
vim.o.winborder = "rounded"

--
-- keymaps
--
local map = vim.keymap.set
vim.g.mapleader = " "

map({ 'n', 'v', 'x' }, '<leader>d', '"+d<CR>')
map({ 'n', 'v', 'x' }, '<leader>y', '"+y<CR>')
map({ 'n', 'v', 'x' }, '<leader>d', '"+d<CR>')
map('n', '<leader>f', ":Pick files<CR>")
map('n', '<leader>s', "<cmd>Pick lsp scope='workspace_symbol_live'<CR>", { desc = 'Search workspace symbols' })
map('n', '<leader>h', ":Pick help<CR>")
map('n', '<leader>e', ":Oil<CR>")

-- lsp
--
vim.lsp.enable({ "lua_ls", "gopls", "jsonls", "templ", "clangd", "rust_analyzer" })

-- Format on Save
vim.api.nvim_create_autocmd("BufWritePre", {
	pattern = "*",
	callback = function(args)
		vim.lsp.buf.format({
			bufnr = args.buf,
			async = false,
			filter = function(client)
				-- prevent tsserver/lua_ls from formatting if you use a dedicated tool like Prettier/Stylua later
				return client.name ~= "ts_ls"
			end,
		})
	end,
})
