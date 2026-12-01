-- Advent of Code via aoc-cli (installed by zinit, see zsh/.zshrc).
-- Needs the adventofcode.com `session` cookie in ~/.adventofcode.session.
-- Layout: ~/repositories/aoc/y<year>/dayNN/{DayNN.kt, input.txt, example.txt, puzzle.md}
-- DayNN.kt prints the part 1 answer on line 1 and part 2 on line 2; submit offers them as defaults.
-- Folders are y2026, not 2026: the package (y2026.day01) must match the path and can't start with a digit.

local root = vim.fn.expand("~/repositories/aoc")
local build = vim.fn.stdpath("cache") .. "/aoc-build" -- compiled classes, kept out of the solutions folder
local last = { key = nil, lines = {} } -- output of the last run on input.txt

-- Day of the current buffer if it lives under root, else today
local function current()
	local y, d = vim.api.nvim_buf_get_name(0):match("/y(%d%d%d%d)/day(%d%d)/")
	if y then
		return tonumber(y), tonumber(d)
	end
	local t = os.date("*t")
	return t.year, t.month == 12 and t.day or 1
end

local function dir(y, d)
	return string.format("%s/y%d/day%02d", root, y, d)
end

local function notify(msg, level)
	vim.notify(msg, level or vim.log.levels.INFO, { title = "AoC" })
end

-- Runs `aoc <args> -y Y -d D` in the day's folder; on_done gets stdout
local function aoc(args, y, d, on_done)
	if vim.fn.executable("aoc") == 0 then
		return notify("aoc-cli not found (zinit installs it on shell start)", vim.log.levels.ERROR)
	end
	local cmd = vim.list_extend(args, { "-y", tostring(y), "-d", tostring(d) })
	vim.system(cmd, { text = true, cwd = dir(y, d) }, function(r)
		vim.schedule(function()
			if r.code ~= 0 then
				return notify(vim.trim(r.stderr ~= "" and r.stderr or r.stdout), vim.log.levels.ERROR)
			end
			if on_done then
				on_done(r.stdout)
			end
		end)
	end)
end

-- Opens puzzle.md in a split on the right, or reloads it if it's already shown
local function show_puzzle(y, d)
	local file = dir(y, d) .. "/puzzle.md"
	local buf = vim.fn.bufnr(file)
	if buf ~= -1 and vim.fn.bufwinid(buf) ~= -1 then
		vim.cmd.checktime(buf)
		return
	end
	vim.cmd("botright vsplit " .. vim.fn.fnameescape(file))
	vim.bo.readonly = true
	vim.cmd.wincmd("p")
end

-- Package per day, so every day can have its own top-level part1/part2
local function package(y, d)
	return string.format("y%d.day%02d", y, d)
end

local function template(y, d)
	return {
		"package " .. package(y, d),
		"",
		"import java.io.File",
		"",
		"fun main(args: Array<String>) {",
		'    val lines = File(args.getOrElse(0) { "input.txt" }).readLines()',
		"    println(part1(lines))",
		"    println(part2(lines))",
		"}",
		"",
		"fun part1(lines: List<String>): Long = 0",
		"",
		"fun part2(lines: List<String>): Long = 0",
	}
end

-- kotlin-lsp only starts inside a project; these files make root one (Gradle itself needn't be installed)
local function ensure_project()
	if vim.fn.filereadable(root .. "/settings.gradle.kts") == 1 then
		return
	end
	vim.fn.mkdir(root, "p")
	vim.fn.writefile({ 'rootProject.name = "aoc"' }, root .. "/settings.gradle.kts")
	vim.fn.writefile({
		'plugins { kotlin("jvm") version "2.4.21" }',
		"repositories { mavenCentral() }",
		'sourceSets { main { kotlin.srcDir(".") } }',
	}, root .. "/build.gradle.kts")
end

local function open(y, d)
	ensure_project()
	local p = dir(y, d)
	vim.fn.mkdir(p, "p")
	local src = string.format("%s/Day%02d.kt", p, d)
	if vim.fn.filereadable(src) == 0 then
		vim.fn.writefile(template(y, d), src)
	end
	vim.cmd.edit(vim.fn.fnameescape(src))

	-- Fetch only what's missing: AoC asks tools not to re-download inputs
	local has_input = vim.fn.filereadable(p .. "/input.txt") == 1
	local has_puzzle = vim.fn.filereadable(p .. "/puzzle.md") == 1
	if has_input and has_puzzle then
		return show_puzzle(y, d)
	end
	local args = { "aoc", "download", "-q", "-o", "-i", "input.txt", "-p", "puzzle.md" }
	if has_input then
		table.insert(args, "-P")
	elseif has_puzzle then
		table.insert(args, "-I")
	end
	aoc(args, y, d, function()
		show_puzzle(y, d)
	end)
end

local function run(input)
	local y, d = current()
	local p = dir(y, d)
	if vim.fn.filereadable(p .. "/" .. input) == 0 then
		return notify(input .. " not found in " .. p, vim.log.levels.WARN)
	end
	vim.cmd("silent! update")
	notify(string.format("Running Day%02d on %s…", d, input))
	local opts = { text = true, cwd = p }
	vim.system({ "kotlinc", string.format("Day%02d.kt", d), "-d", build }, opts, function(c)
		if c.code ~= 0 then
			return vim.schedule(function()
				notify(vim.trim(c.stderr), vim.log.levels.ERROR)
			end)
		end
		-- Top-level main in DayNN.kt compiles to class DayNNKt
		local class = string.format("%s.Day%02dKt", package(y, d), d)
		vim.system({ "kotlin", "-cp", build, class, input }, opts, function(r)
			vim.schedule(function()
				if r.code ~= 0 then
					return notify(vim.trim(r.stderr), vim.log.levels.ERROR)
				end
				local out = vim.trim(r.stdout)
				if input == "input.txt" then
					last = { key = y .. "/" .. d, lines = vim.split(out, "\n") }
				end
				notify(out)
			end)
		end)
	end)
end

local function submit()
	local y, d = current()
	vim.ui.input({ prompt = "Part (1/2): ", default = "1" }, function(part)
		if part ~= "1" and part ~= "2" then
			return
		end
		local default = last.key == y .. "/" .. d and last.lines[tonumber(part)] or ""
		vim.ui.input({ prompt = string.format("Day %d part %s answer: ", d, part), default = default }, function(answer)
			if not answer or vim.trim(answer) == "" then
				return
			end
			aoc({ "aoc", "submit", part, vim.trim(answer), "-w", "80" }, y, d, function(out)
				notify(vim.trim(out))
				-- Part 2 text only appears after part 1 is solved, so refresh the description
				if out:find("right answer") then
					aoc({ "aoc", "download", "-q", "-o", "-P", "-p", "puzzle.md" }, y, d, function()
						show_puzzle(y, d)
					end)
				end
			end)
		end)
	end)
end

vim.keymap.set("n", "<leader>ao", function()
	local y, d = current()
	vim.ui.input({ prompt = "Day (or day year): ", default = tostring(d) }, function(s)
		local day, year = (s or ""):match("^%s*(%d+)%s*(%d*)%s*$")
		if day then
			open(tonumber(year) or y, tonumber(day))
		end
	end)
end, { desc = "[A]oC [O]pen day" })
vim.keymap.set("n", "<leader>ar", function()
	run("input.txt")
end, { desc = "[A]oC [R]un on input" })
vim.keymap.set("n", "<leader>ae", function()
	run("example.txt")
end, { desc = "[A]oC run on [E]xample" })
vim.keymap.set("n", "<leader>as", submit, { desc = "[A]oC [S]ubmit answer" })
vim.keymap.set("n", "<leader>ad", function()
	local y, d = current()
	aoc({ "aoc", "download", "-q", "-o", "-P", "-p", "puzzle.md" }, y, d, function()
		show_puzzle(y, d)
	end)
end, { desc = "[A]oC refresh [D]escription" })
