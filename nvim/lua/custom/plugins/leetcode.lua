return {
	"kawre/leetcode.nvim",
	cmd = "Leet",
	dependencies = {
		"nvim-telescope/telescope.nvim",
		"nvim-lua/plenary.nvim",
		"MunifTanjim/nui.nvim",
	},
	keys = {
		{ "<leader>ll", "<cmd>Leet<CR>", desc = "[L]eetcode dashboard" },
		{ "<leader>lr", "<cmd>Leet run<CR>", desc = "[L]eetcode [R]un tests" },
		{ "<leader>ls", "<cmd>Leet submit<CR>", desc = "[L]eetcode [S]ubmit" },
		{ "<leader>lc", "<cmd>Leet console<CR>", desc = "[L]eetcode [C]onsole (test cases)" },
		{ "<leader>ld", "<cmd>Leet desc<CR>", desc = "[L]eetcode toggle [D]escription" },
		{ "<leader>lp", "<cmd>Leet list<CR>", desc = "[L]eetcode [P]roblem list" },
		{ "<leader>lt", "<cmd>Leet tabs<CR>", desc = "[L]eetcode open [T]abs" },
		{ "<leader>lL", "<cmd>Leet lang<CR>", desc = "[L]eetcode change [L]anguage" },
	},
	opts = {
		lang = "java",
		hooks = {
			-- some shitty workaround to make the linter work with leetcode problems
			["enter"] = {
				function()
					local home = vim.fn.stdpath("data") .. "/leetcode"
					vim.fn.mkdir(home .. "/.git", "p")
					vim.fn.chdir(home)
				end,
				-- the desktop pet reacts to the verdict of a submit (not of a test run)
				function()
					local interpreter = require("leetcode.api.interpreter")
					local handle_item = interpreter.handle_item
					interpreter.handle_item = function(self, item)
						item = handle_item(self, item)
						if item._.submission then
							require("custom.pet").judged(item._.success)
						end
						return item
					end
				end,
			},
		},
	},
}
