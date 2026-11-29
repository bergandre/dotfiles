---
name: log
description: Log what the user ate or drank to their MyFitnessPal diary - single products ("I had a Kārums сырок"), dishes from the Obsidian cooking board (wraps and other recipes with tracked КБЖУ), or a whole day dictated at once. Use whenever the user says they ate, drank or cooked-and-ate something, asks to log/track/add food to MFP, or asks to fix an entry already logged (/myfitnesspal:log).
argument-hint: "[what you ate, when]"
---

# MyFitnessPal: log food

Tools are `mcp__myfitnesspal__*` (load with ToolSearch). If the server is not
connected, say so in one line with the likely fix and stop - never log into a
note or file instead:
- `ENOENT ... uvx` -> uv is missing or was installed after the session started: `/mcp` reconnect or restart.
- auth / 401 / login errors -> the cookie expired: the user runs `! uvx mfp-mcp auth` and pastes a fresh `__Secure-next-auth.session-token`.

## 1. Read the request

- **Meal**: breakfast / lunch / dinner / snacks. "утром", "на завтрак" ->
  breakfast; "в обед" -> lunch; "вечером", "на ужин" -> dinner; between meals ->
  snacks. If the user names none, ask in the same question as anything else,
  or default to snacks and say so.
- **Date**: today unless the user says otherwise ("вчера" -> yesterday's date,
  passed as `date`).
- **What and how much**: product, flavour/variant, size or grams.

Only one question per item, and only when the variant changes the numbers
noticeably (flavour, size, fat %). Offer the likely default as the first
option so a one-word answer is enough.

## 2. Find the entry

1. Pinned first: if the user logged this before, `fitness_log_food(query=...)`
   reuses the pin. `fitness_list_food_pins` shows what is pinned.
   Recent history weighs most when unsure which item it is: the user eats the
   same things often. `fitness_bulk_export` (last 30 days) is too big to read
   whole - its output lands in a file; `grep '"name"'` it for the brand or product.
   "My usual X" / "the X combo" -> find the group of entries that repeats in one
   meal across days (e.g. the tuna pasta: Divella fusilli 80 g, Kaija tuna 110 g,
   Luglio oil 7 ml, Heinz ketchup 5 g, Mutti sauce 100 g) and replay it with the
   same entries and amounts - match each by name and kcal from the history.
2. Otherwise `fitness_draft_food(query, meal, date)`. Search in the label's
   language (Latvian brand names find more than Russian ones), with the brand
   and variant in the query.
3. Pick the option by numbers, not by name. MFP entries are mostly user-made
   and often wrong:
   - label values known (from the user, a photo, or the cooking board's
     `Ингредиенты.md`) -> the entry whose per-100 g values match them;
   - otherwise prefer `verified`, then the brand's own entry with a realistic
     per-100 g (a "1 gram = 260 kcal" serving is a broken entry - skip it);
   - several equal options -> the most plausible, and say "не уверен" in the report.
4. Serving: for weighed food use the `1 g` serving with `quantity` = grams (exact);
   for a packaged unit use the container serving if its weight is right.
   Log with `fitness_log_food(draft_id, option, serving, quantity, meal)`.
   Logging pins the choice by default - keep it, so repeats are one call.

## 3. From a photo or a receipt

Photos of food or packaging, and receipts (Circle K, shops, restaurants). Read
every food line first:
- Receipt sub-lines are modifiers that change the numbers - size
  (`XL - 450ml`), milk (`Alma govs piens`), extras - even at 0.00 €. `Deposit`
  lines and non-food items are skipped.
- Name, size and modifiers form the search query; keep the receipt's language.

Then find nutrition per item, stopping at the first step that gives numbers:
1. **WebSearch for official values** - the brand's or chain's own site, retailer
   label listings (several retailers agreeing counts as official).
2. **Claude in Chrome** (load the `claude-in-chrome` skill) on the official
   site, for pages search cannot read. Extension not connected -> say so in one
   line and go on, don't retry.
3. **MFP database** - a user-made entry for exactly this product and size
   (`fitness_draft_food`), sanity-checked per 100 g/ml.
4. **WebSearch for unofficial values** - fatsecret, fitatu, openfoodfacts, other
   countries' versions of the product.
5. **Estimate by eye** - from the photo (portion size, visible fat/sauce) or
   from a typical recipe for the size; say it is an estimate.

Known official sources (check these first, they beat any search):
- **Circle K Latvia** - `https://foodinfo.circlekeurope.com/lv`: per-100 g and
  per-portion values for every hot food and drink. Search with the box on the
  products page (`/lv/products/?searchShow=true`); drinks open an options form
  first (milk, sugar) - tick what the receipt says, sugar only if listed, then OK.
  The portion is one size (coffee 233 ml): scale per 100 ml to the receipt's size.
  `MIX` on a burger means one chicken + one beef patty - a different product.
  Wolt's Circle K item pages link here too.

Log against an MFP entry whose numbers match what the best step found. The
user's own foods (My Foods - home cooking, restaurants they eat at) show up in
`fitness_draft_food` too; they are the user's numbers, prefer them.

Nothing within ~5% per 100 g -> create the food yourself (the MCP server
cannot; the website can), once the user says yes:
1. Claude in Chrome -> `https://www.myfitnesspal.com/food/submit`. Not logged in
   -> the user logs in (never type the password or pass the Cloudflare check).
2. Step 1: brand + description in the product's own language -> Continue ->
   duplicate list: if one matches the numbers, use it instead; else Create Food.
3. Step 2 (`/food/new`): serving value + unit (`1` / `burger (338 g)`, or
   `100` / `g` for weighed food), calories, fat, saturated, sodium (mg = salt g
   × 400), carbs, sugars, protein - via `find` refs + `form_input`. Leave "add
   to diary" off and "let other members use this food" unchecked (private).
   Screenshot the form, then Save Changes; it lands on My Foods.
4. Log it through the MCP (`fitness_draft_food` finds it as option 1) so it gets
   pinned, then close the tab. Unclear item or meal -> ask once, with the
likely answer first. In the report, name the step each item's numbers came from.

## 4. Dishes from the cooking board

Recipes live in `~/Documents/obsidian/syncreborn/boards/ck/`. A dish with its own
folder (`<Блюдо>/<Блюдо>.md` + `<Блюдо>/Ингредиенты.md`) has per-portion
amounts and label values for every product.

- Log a dish as its ingredients, one entry each, with the recipe's grams and the
  label values from `Ингредиенты.md` to pick entries. MFP via this server has no
  custom-recipe or quick-add, and per-ingredient entries stay correct when the
  user swaps a component.
- Weights as the recipe states them: most meat is raw weight; where the recipe
  says cooked (the chicken wrap: 100 g cooked = ~140 g raw), log the raw
  equivalent against a raw-product entry.
- Vegetables under ~20 kcal for the whole set: skip them unless the user wants
  every gram, and say so in the report.
- If the user changed the portion ("today I put 150 g chicken"), log what they
  actually ate. If it is a lasting change to the recipe, offer to update the
  note (skill `cooking`), don't do it silently.

## 5. Report

Short, after logging:
- one table: entry as MFP shows it | kcal;
- the day's total vs goal from the last tool result (`К · Б · Ж · У` and `X / goal kcal`);
- one line for every deviation over ~10 kcal from what the recipe or label says
  (no matching entry, skipped vegetables, guessed variant).

## Fixing entries

Wrong item or amount -> `fitness_modify_food` (deletes and re-adds in one call);
logged by mistake -> `fitness_delete_food`. Both match by name within the meal
and date; use the name exactly as the diary shows it. Some names contain
non-breaking spaces (`Pork\xa0loin`) and never match when typed - query a
single word unique within the meal instead (`Tesco`).
