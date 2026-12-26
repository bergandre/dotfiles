---
name: review
description: Review a LeetCode / NeetCode problem the user has already solved in Java - correctness, time and space complexity, Java style, then alternative approaches that Claude names and the user builds - then queue the tools they were shaky on for flashcards and save the review as a note when the user has not written one by hand. Use when the user says they solved or submitted a problem, asks to review or discuss their solution, or asks how else it could be solved (/leetcode:review).
argument-hint: "[problem, e.g. 692 or top-k-frequent-words; default: the last edited solution]"
---

# leetcode: review

Read `~/.claude/skills/leetcode/rules.md` first.

Problem: $ARGUMENTS

Only for a problem the user has solved. Not solved yet: stop, offer `leetcode:toolbox`.

## 1. The solution

Solutions are in `~/.local/share/nvim/leetcode/` (`<number>.<slug>.java`, NeetCode ones
in `neetcode/<section>/`). No argument: the most recently changed `.java` there; say
which one was taken. Not sure of the exact statement or constraints: ask the user to
paste them rather than guess.

## 2. Their solution first

One point at a time, waiting for the answer:

1. Ask the user for the time and space complexity, then check it. Wrong: say which
   line costs what, let them correct it.
2. Correctness: edge cases it misses, if any. Verify with a run when not certain.
3. Java style: only what an interviewer would notice (raw types, naming, a needless
   copy). Not a lint pass.

## 3. Alternatives

Name what else would work and its complexity, and ask what it would change:
"a heap instead of a full sort - what would that cost?". The user sketches or codes
it, Claude checks. Write the full code only when the user asks for it.

## 4. Leave behind

- **Toolbox:** a tool that came up here and is missing from its theme's
  `ai toolbox.md` gets its line added.
- **Card queue:** for each tool the user did not know or used shakily, append one
  line under `## To cards` in `java/<Theme>/ai notes.md`, as the `anki` skill
  describes that queue: the tool, and what went wrong in brackets. About the tool,
  never about this problem. A gap in counting complexity goes to `java/Big O/`. The user works through the queue later with `/anki`.
- **Problem folder:** `java/LeetNeetCode problems/<Problem>/`, laid out as `rules.md`
  says. Create it when missing.
  - Copy the accepted solution into it as `<problem-slug>.java`, unchanged: plain
    code, always present, replacing an older copy. Put the same code into
    `<Problem> solution.md` (format in `rules.md`).
  - Write `<Problem> review.md`, as described below.
  - The user's own `<Problem>.md` is never edited. When it has a review of theirs,
    name the one or two things worth adding to it (a gotcha, the complexity); do
    not write them there.

Tell the user in one line what was added and where.

## The review note

A record of what was discussed, for reading again later. `Encode and Decode
Strings/Encode and Decode Strings review.md` is the model.

- Frontmatter `tags: [ai]`, `topic: leetcode/review`, `updated`. In the language of
  the chat.
- First line after the title: what was reviewed and when. Link the user's note
  `[[<Problem>]]` if it exists.
- Then always the accepted solution in full, in a `## Решение` / `## Solution`
  section.
- One numbered section per point discussed: the code as it was, why it matters, the
  code as it can be. Complexity and alternatives get their own sections.
- Only what came up in this review. A point noticed but not discussed goes as one
  line under a last section "not discussed yet", without its answer.
- Code of an alternative only if it was shown in the chat.
- A later review of the same problem adds to the note instead of making a second one.
