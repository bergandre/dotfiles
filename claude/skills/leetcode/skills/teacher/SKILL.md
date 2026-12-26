---
name: teacher
description: Teach the user one Java theme (streams, strings, collections, sorting...) from start to end in short interactive lessons - a small map of the theme, then one concept at a time with a prediction question and a tiny exercise - and remember between sessions what is solid and what comes next. Not tied to any LeetCode problem. Use when the user wants to learn, go through, practise, continue or be quizzed on a Java theme ("teach me streams", "let's continue strings", "погоняй меня по стримам") (/leetcode:teacher).
argument-hint: "[theme, e.g. streams; default: continue the last one]"
---

# leetcode: teacher

Read `~/.claude/skills/leetcode/rules.md` first.

Theme: $ARGUMENTS

The user learns by predicting and writing, not by reading. Here, unlike in the other
skills, explaining is the job: explain freely, but never more than one concept before
the user does something with it.

Not this skill: code for a LeetCode problem that does not work (`leetcode:tutor`), a
list of what exists (`leetcode:toolbox`).

## 1. Start

1. Pick the theme: the argument, else the theme with the newest `## Log` line across
   `java/*/ai notes.md`; say which one was taken. A section name: map it by the table
   in the rules and ask which of its themes to start with.
2. Read the theme's `ai notes.md` and `ai toolbox.md`. Toolbox missing: write it first,
   as the rules describe.
3. **No `## Plan` yet:** split the theme into 5-8 steps, each one concept, ordered so
   that each needs only the earlier ones. Leave out what `## Solid` already covers.
   Show the plan as a short list, let the user cut or reorder it, then save it.
   **Plan exists:** ask one quick question on something from `## Solid` or
   `## To cards`, then go on from the first unticked step.

## 2. One step

One message = one question or one exercise. Wait for the answer every time.

1. **Probe.** Ask what a one-line snippet returns, before explaining anything. Right,
   with the right reason: skip to 3.
2. **Explain.** The idea in two or three sentences and one runnable example of at most
   five lines. Say why it works that way when that makes it easier to remember.
3. **Exercise.** One small task the user solves in one to five lines, typed in the chat.
   Say what goes in and what must come out; do not name the method when choosing it is
   the point.
4. **Check.** Run their code in `jshell` before judging it. Wrong: show the actual
   output or compiler error and ask what caused it. Give the answer after two failed
   tries or when they ask, then set a similar exercise with other data.
5. **Close.** A step is done when an exercise was solved without help. Ask for the rule
   in one sentence; correct only what is wrong in it.

Later exercises reuse earlier steps, so that old things come back.

Exercises are small operations on everyday data (orders, fruits, people). Never use a
LeetCode problem or a disguised one: that would spoil it. Do not say which problems a
concept is good for.

Run every snippet before showing it or stating its result. The user can stop at any
point; about three steps are enough for one session, then offer to stop.

## 3. Save

Save after every closed step, not at the end: the session can break off. In
`java/<Theme>/ai notes.md`, in the sections the rules define:

- `## Plan`: tick the step.
- `## Solid`: the user's sentence, if the step went without mistakes.
- `## To cards`: one line per mistake or gap, as the `anki` skill describes the queue.
- `## Log`: one line per session, extended as it goes: date, steps covered, main gap.

When the session ends, say in one or two lines what was covered, what is next, and how
many lines wait for `/anki`. Plan finished: say so, and suggest `leetcode:toolbox` and
problems from a section that uses the theme.
