-- Java: always indent with 4 spaces, grv extracts a variable
vim.api.nvim_create_autocmd("FileType", {
	pattern = "java",
	callback = function()
		vim.bo.expandtab = true
		vim.bo.tabstop = 4
		vim.bo.shiftwidth = 4
		vim.bo.softtabstop = 4

		vim.keymap.set({ "n", "x" }, "grv", function()
			require("java").refactor.extract_variable()
		end, { buffer = true, desc = "Extract [V]ariable" })
	end,
})
