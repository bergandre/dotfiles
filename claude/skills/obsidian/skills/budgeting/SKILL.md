---
name: budgeting
description: Log spends and payments into the user's monthly budget in Obsidian (Budget Planner plugin), and change the month's plan. Use whenever the user says they spent or paid something ("gas 45", "wolt 13", "paid rent"), sends a screenshot of bank or app transactions, asks how much is left in a category or the month, wants to move money between lines, add a category, or start next month's budget (/obsidian:budgeting).
argument-hint: "[spends in free text, e.g. gas 45, coffee 2.95]"
---

# Budgeting

The budget lives in `~/Documents/obsidian/supernova-reborn/info/budgets/`, one note per
month: `<Month>/<Month> budget.md`. Read `info/budgets/CLAUDE.md` first: it holds the
current month's context (income, buffer, open questions).

## The note

Only one ` ```budget ` code block, nothing else: no prose, tables or headings.
- Category line: `Name:` at the start of the line.
- Row: a tab, then `[ ] | Name | Amount | Comment`. Pad the name to 25 characters like
  the rows around it. The comment is optional.
- The plugin shows the sum of each category and the sum of its **unticked** rows.
  It hides the unticked sum when it is ≤ 0.

## Fixed and variable lines

- **Fixed** (rent, bills, subscriptions, gym, Lyuba): one row, ticked `[x]` when paid. If
  the real amount differs, correct the amount when ticking.
- **Variable** (store, eating out, coffee, gas, Bolt, gifts, wishlist, …): a plan row
  that is never changed, and each spend is a new **unticked row with a negative amount**
  right under it: `[ ] | Gas | -45 | 11.12`. The comment is the date `DD.MM`, plus the
  merchant when useful (`Wolt, 10.12`). The category's unticked sum is then what is left.
- Each variable line that needs its own "left" figure is its own category (Food holds only
  Store; Eating out and Coffee are separate).
- Unplanned costs (fines, repairs, orders outside the plan): a row in the `Unplanned:`
  category at the bottom.

## Logging

1. Map each spend to a line. Ask only when the merchant does not decide it:
   - Wolt, Bolt Food, restaurants → Eating out
   - Rimi, Maxima, Lidl, Top, grocery → Store
   - Coffee shops → Coffee
   - Circle K, Neste, Virši, Viada → Gas
   - Bolt / taxi rides → Bolt
2. Date: today unless the user or the screenshot says otherwise. A screenshot can be cut
   off: log what is visible and say what was not.
3. A line with no plan row yet: add the category with a plan row, and ask how much to
   plan. If the money comes from another line, lower that line by the same amount so the
   month's total stays the same.
4. A wishlist purchase also goes to `boards/cons/Wishlist.md` (see `boards/cons/CLAUDE.md`).
5. Edit with a short script or exact replacement, never by rewriting the whole note.

## After every edit

- Reply in a few lines: what was logged, and what is left in each touched category
  (plan + negative rows). Say when a category is over.
- Remind the user once per conversation: the plugin does not redraw after an outside
  edit, press **Cmd+E twice**.

## Plan changes

- Moving money between lines: change both plan rows, total stays the same; note it in
  `info/budgets/CLAUDE.md` under the month.
- Raising the total: say what it does to the buffer (`info/budgets/CLAUDE.md`).
- Next month: copy the previous month's categories and plan rows only (unticked, no
  negative rows, no Unplanned rows) into `<Month>/<Month> budget.md`, then go through the
  changes with the user. Ask before creating it.
