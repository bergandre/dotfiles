---
name: toolbox
description: Show which Java tools exist for a theme before the user starts LeetCode problems on it (strings, collections, sorting, streams...), or find the tool for a step the user has already thought of ("how do I sort map entries by value", "is there something to count characters") - without looking at the problem and without hinting at its solution. Use when the user starts a LeetCode / NeetCode section or theme, asks what Java offers for something, or asks mid-problem how to do one concrete step in Java (/leetcode:toolbox).
argument-hint: "[theme or section, e.g. strings | or a step, e.g. sort entries by value]"
---

# leetcode: toolbox

Read `~/.claude/skills/leetcode/rules.md` first.

Argument: $ARGUMENTS (if empty, take it from the conversation, else ask)

Never open the problem statement or the user's solution files in this skill, and do
not ask which problem it is. What is not read cannot be spoiled.

## A theme or section: open the box

1. Section name -> its themes by the table in the rules. A theme name -> that theme.
2. For each theme, read `java/<Theme>/ai toolbox.md`. Missing: write the full set now,
   in the format from the rules.
3. Show the boxes in chat as they are in the notes and give the paths, so the user can
   keep them open next to the editor.

No ranking, no "you will need this one", no typical-problem examples.

## A step: find the tool

The user names what they want to do. The idea is theirs; only supply the tool.

1. Answer with the tool: the call, its signature, and one tiny example on unrelated
   data (fruits, not the user's words or numbers).
2. Answer exactly what was asked. Do not say whether the step is a good idea, what
   comes next, or that a better tool exists - alternatives belong to `leetcode:review`
   after the problem is solved.
3. If the tool is not in its theme's `ai toolbox.md`, add its line (create the note
   with the full set if the theme has none yet) and say so in one line.

A question about how a tool from the box works ("how do I use `thenComparing`?") is
answered the same way, in chat only.
