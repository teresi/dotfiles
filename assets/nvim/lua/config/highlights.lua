-- global overrides for any colorscheme

-- [[ Custom highlight groups ]]
local function set_highlights()
	vim.api.nvim_set_hl(0, "WinSeparator", { fg = "#FFFF5F" })
	vim.api.nvim_set_hl(0, "TabLineFill", { fg = "#000000" })
	vim.api.nvim_set_hl(0, "Folded", { bg = "#000000" })

	local comment = vim.api.nvim_get_hl(0, { name = "Comment" })
	comment.italic = true
	vim.api.nvim_set_hl(0, "Comment", comment)

	-- wildcharm is missing the 'Function' group, assign a value from wildcharm's list
	-- these are good options: 2, 4, 5, 10,
	-- SEE: ~/.local/share/nvim/runtime/colors/wildcharm.vim
	local ansi = vim.g.terminal_ansi_colors
	if ansi then
		vim.api.nvim_set_hl(0, "Function", { fg = ansi[14] })
	end
end

-- Apply after every colorscheme change
vim.api.nvim_create_autocmd("ColorScheme", {
	group = vim.api.nvim_create_augroup("CustomHighlights", { clear = true }),
	callback = set_highlights,
})

-- Apply once during startup
set_highlights()
