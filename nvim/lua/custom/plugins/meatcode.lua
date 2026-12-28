return {
	"urwrstkn8mare/meatcode.nvim",
	cmd = "MeatCode",
	dependencies = { "nvim-telescope/telescope.nvim", "nvim-lua/plenary.nvim" },
	keys = {
		{ "<leader>nn", "<cmd>MeatCode<CR>", desc = "[N]eetcode home" },
		{ "<leader>nm", "<cmd>MeatCode roadmap blind75<CR>", desc = "[N]eetcode road[M]ap (Blind 75)" },
		{ "<leader>np", "<cmd>MeatCode list<CR>", desc = "[N]eetcode [P]roblem list" },
	},
	opts = {
		lang = "java",
		list = "blind75",
		-- inside the leetcode dir, so the jdtls/spring-boot workarounds apply here too
		solutions_dir = vim.fn.stdpath("data") .. "/leetcode/neetcode",
	},
	config = function(_, opts)
		-- meatcode whitelists languages it can run locally; NeetCode's judge also takes Java,
		-- so allow it and let runs go to the judge
		local lang = require("meatcode.lang")
		local supported, all = lang.supported, lang.all
		lang.supported = function(l)
			return l == "java" or supported(l)
		end
		lang.all = function()
			return vim.list_extend(all(), { "java" })
		end

		-- NeetCode's judge pastes the solution inside its own class, where imports don't compile;
		-- blank them on the way out (the file keeps them for jdtls, line numbers still match)
		local api = require("meatcode.api")
		for _, name in ipairs({ "run", "submit" }) do
			local send = api[name]
			api[name] = function(id, code, l, ...)
				if l == "java" then
					code = ("\n" .. code):gsub("\n[ \t]*import%s[^;\n]*;", "\n"):sub(2)
				end
				return send(id, code, l, ...)
			end
		end

		-- start Java files with java.util.* like leetcode.nvim does. meatcode only seeds imports for
		-- python, in a local function; closures share upvalues, so replacing it through reset()
		-- also covers opening a new problem
		local reset = require("meatcode.ui.problem").reset
		for i = 1, debug.getinfo(reset, "u").nups do
			local name, seed = debug.getupvalue(reset, i)
			if name == "editor_seed" then
				debug.setupvalue(reset, i, function(s, code)
					code = seed(s, code)
					if s.lang == "java" and not ("\n" .. code):find("\n%s*import%s") then
						code = "import java.util.*;\n\n" .. code:gsub("^%s+", "")
					end
					return code
				end)
				break
			end
		end

		require("meatcode").setup(opts)

		-- the desktop pet reacts to the verdict; meatcode has no hook for it
		for _, backend in ipairs(require("meatcode.providers").all()) do
			local submit = backend.submit
			backend.submit = function(problem, meta, code, l, cb)
				return submit(problem, meta, code, l, function(err, data)
					if not err then
						vim.schedule(function()
							require("custom.pet").judged(backend.normalize_submission(data).accepted)
						end)
					end
					return cb(err, data)
				end)
			end
		end
	end,
}
