-- C++ semantic highlighting
local highlights = {
	["@lsp.type.variable.cpp"] = { link = "Identifier" },
	["@lsp.type.method.cpp"] = { link = "Function" },
	["@lsp.type.namespace.cpp"] = { link = "PreProc" },
	["@lsp.type.class.cpp"] = { link = "Type" },
	["@lsp.type.enum.cpp"] = { link = "Constant" },
}

for group, opts in pairs(highlights) do
	vim.api.nvim_set_hl(0, group, opts)
end
