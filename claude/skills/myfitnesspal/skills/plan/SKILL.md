---
name: plan
description: Advise what the user should eat for the rest of the day (or a given day) to fit their calorie and macro (КБЖУ) goals, from what is already in the MyFitnessPal diary and the recipes on the Obsidian cooking board. Use whenever the user asks what to eat, what to cook today, how to fit or close their КБЖУ / calories / protein, or what is left for the day (/myfitnesspal:plan).
argument-hint: "[day, or what is in the fridge]"
---

# MyFitnessPal: what to eat

Tools are `mcp__myfitnesspal__*` (load with ToolSearch). This skill only advises;
logging what was eaten is the `log` skill.

Two boards in `~/Documents/obsidian/supernova-reborn/boards/`: `ck/` holds the
dishes (recipes and their КБЖУ), `fit/` holds the goal (weight targets,
measurements, the MFP export). A plan the user wants to keep is a note in
`fit/` that links to `ck` recipes; never write goals into a recipe.

## How the user wants to eat

These come from the user and outrank a tidy calorie fit:

- **Variety matters.** Don't put the same dish twice in one day, and don't
  repeat what the diary already shows for today. Different variations of one
  recipe (pork wrap and salmon wrap) count as different dishes; two identical
  wraps do not.
- **Often and small beats rarely and big.** The user's own example: ~600 kcal
  every 3 hours is better than one 1200 kcal meal in 6 hours. Split what is left
  into meals of roughly 500-700 kcal about 3 hours apart, instead of one or two
  large ones.

## 1. What is left

- `fitness_get_day` -> eaten so far (kcal, Б, Ж, У) and `goal_calories`. Plan
  against that `goal_calories`.
- The MCP server returns no macro goals. The split on the goals page
  (`myfitnesspal.com/account/my-goals`) is protein 20% / fat 30% / carbs 50%;
  apply it to the day's calorie goal. Re-read the page through Claude in Chrome
  if the user says the goals changed.
- Remaining = goal - eaten, per number.

## 2. What to pick from

- Recipes with tracked КБЖУ on the cooking board,
  `~/Documents/obsidian/supernova-reborn/boards/ck/` (`grep -rlE "КБЖУ|ккал"`): the
  `## Сводка` table of a recipe folder has per-portion numbers for each variation.
- `fitness_list_food_pins`: recently logged products are a hint of what is at
  home - a hint, not a fact. The fridge is unknown unless the user says.
- Ready products the user eats often (pins, diary history) for small meals and
  snacks. Take their numbers from the pin or `fitness_search_food`, don't guess.

## 3. Build the plan

1. Number of meals = remaining kcal / ~600, rounded; space them ~3 hours apart
   from now until the evening.
2. Fill each meal with a different dish, fitting calories first, then protein,
   then fat and carbs.
3. Sum the day (eaten + planned) and compare with the goal.

## 4. Report

In the user's language, short:
- eaten / goal / remaining in one line;
- one table: meal (with rough time) | dish | `К · Б · Ж · У`;
- the day's total vs goal, and one line on any macro that misses by more than ~15%;
- say plainly which numbers were not checked (a product without known КБЖУ).

Don't log anything here. When the user says they ate it, the `log` skill takes over.
