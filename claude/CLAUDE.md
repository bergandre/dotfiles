# Global instructions for Claude Code

# Personal preferences
- answer in the same language that i prompted , код и коммиты — по-английски.
- Коммиты: conventional commits, imperative, без "This commit...".
- Если не уверен — скажи "не уверен", а не выдумывай правдоподобное.
- It is fine to delete temporary and placeholder files, however in general, consult before doing destructive actions
- Я учусь: когда используешь неочевидный приём, одной строкой поясни почему.
- Commands you show me or write into notes: the barest form that works. Add a flag only if it is required or clearly worth it (e.g. a real speed-up); no flags that restate defaults or are there out of caution.

## Working style
- Any todo I mention goes to TickTick (skill ticktick:add) — never into notes or files.
- When we work through TickTick todos, close each task (skill ticktick:done) as soon as its outcome is agreed. Use judgement: if I move on without objecting to your resolution, treat that as agreement, close it, and tell me in one line that you did.

## Obsidian
Where notes go (local file, not in this repo):
@~/.claude/obsidian-vaults.md

## Repos
My ricing is several repos, not just dotfiles (local file, not in this repo):
@~/.claude/repos.md

## Naming
Pick one separator and never mix: **kebab-case** for anything on disk (files, folders, repos, vaults) → `supernova-vault-reborn`.
- Why kebab-case: there is no Shift to press, it is safe in URLs, and it does not rely on letter case, which matters because macOS filesystems are case-insensitive by default (`supernovaVault` and `supernovavault` collide there).
- Inside code: follow the language rather than your taste, so `snake_case` for shell, Python and Lua variables, and `camelCase` for Java and JS.
- Mixing `_` and `-`: this is only justified when the two mean different things, with `_` separating fields and `-` separating words inside a field, as in `2026-12-06_backup-home_v2`. With no fields, use one separator.

## Git / commits

## Communication
- Keep chat replies short: the answer or the next question first, in a few lines. No recaps of earlier work, no restated tables or lists I have already seen, no "what I left alone" inventories unless I ask.
- A question turn is the question plus your recommendation in one or two sentences. Details only if I ask for them.
- This is about chat replies. Notes and documents I ask for stay as complete as they need to be.
