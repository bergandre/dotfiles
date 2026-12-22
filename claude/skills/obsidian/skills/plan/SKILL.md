---
name: plan
description: Make a dated plan note for one goal in an area of the user's life (read a book by a date, a training block, a study sprint) in the supernova-reborn vault - a day-by-day benchmark table with milestones, sized against the user's real calendar, with its rules kept as rule cards in rules/<area>/. Use when the user wants a plan, a benchmark or a schedule to finish something by a date (/obsidian:plan).
argument-hint: "[what to finish and by when]"
---

# Plan

Vault: `~/Documents/obsidian/supernova-reborn`. Read its `CLAUDE.md` and `boards/CLAUDE.md` first.

A plan is one note: what to finish, by when, and a number to hit each day. Example to copy the shape from:
`boards/lit/plans/2026-12-21 – 2027-01-23 Идиот.md`, with its rules in `rules/reading/`.

| What | Where |
|---|---|
| Plan note | `boards/<board>/plans/<start> – <end> <name>.md`, dates as `YYYY-MM-DD` |
| Rules of the area | `rules/<area>/<Rule name>.md`, one card per rule |
| List of rules | `rules/Rules.md`, one section per area |

Job-hunt plans are not made here: they live in the `glava7` vault.

## 1. Get the facts

Ask one question at a time, each with a recommended answer. Look up what can be looked up.

- The deadline, and whether something real happens on it.
- The unit of progress and the total (chapters, problems, sessions). Count in the unit the user can check at a glance.
- The real calendar: work days, gym, trips, days off. Ask; do not assume from older notes.
- Other active plans (`boards/*/plans/`, `glava7/framework/`), so two plans do not claim the same hours.

## 2. Size it

- Time per unit, as an estimate, with one early session named as the pace test.
- Aim to finish before the deadline and leave the days in between as spare.
- Test the numbers sceptically before showing them: the user's plans run optimistic. A floor that holds on a bad day beats a number that looks good.
- Say what the plan costs (which evenings, which other thing gets less).

## 3. Write the note

`tags: [ai]`, in the language the user wrote in. Tables only, a few words per cell:

- **Days**: one row per day: date, when in the day, amount, and "through" (where the user is at the end of that day).
- **Milestones**: the few dates that matter.
- **Time**: per day type and per week.
- **Rules**: links to the rule cards, as in `rules/Rules.md`. No rule text in the plan. A fact that belongs to this plan only (the date of the pace test) is one plain line.

## 4. Rules go to the rules folder

Every rule the plan relies on is a card in `rules/<area>/`, written as the `glava7:rule` skill describes (callout, icon, tooltip-sized, in Russian like the other cards). Reuse the cards the area already has; add only the new ones, and list them in the area's section of `rules/Rules.md`.

## 5. Report

The path of the note, the new rule cards, and what was guessed. Todos go to TickTick (`ticktick:add`), never into the note.
