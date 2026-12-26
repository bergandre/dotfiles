---
name: anki
description: Make or update spaced-repetition flashcards in an Obsidian vault (Spaced Repetition plugin) - one note per card, kept beside the notes of its topic, built from a source the user names (their own note, a word list, game data). Use when the user wants cards, a deck, flashcards, "anki", or to memorize / drill / learn by heart something (/anki).
argument-hint: "[what to memorize, and from which note or source]"
---

# anki: flashcards beside the notes

Make cards for: $ARGUMENTS

There is no flashcard vault. Cards live in the vault of their topic (map:
`~/.claude/obsidian-vaults.md`), so a card can link to the notes it comes from.
Review queues are per vault. The model deck is
`~/Documents/obsidian/gaming/diablo4/cards/materials/` - read two of its cards before
writing a new deck.

## 1. Where

| What | Where |
|---|---|
| Cards | `<vault>/<topic>/cards/<deck>/<Card name>.md` |
| Images | `<vault>/<topic>/cards/<deck>/icons/` |
| Generator, if any | `<vault>/<topic>/cards/gen_<deck>.py` |
| Tag | `#flashcards/<topic>/<deck>` |

`<topic>` is the existing topic folder (`diablo4`, `english`, `kubernetes`); do not
create a topic folder for cards alone - ask. `<deck>` is one kind of thing
(`materials`, `words`, `kubectl`). Lowercase, no spaces.

## 2. Source - never from memory

Every fact on a card comes from a source the user named or approved:

- **The user's own note** (the default in `tech` and `languages`): cards are cut from what
  they wrote. A fact that is not in the note is not a card - say what is missing, do not
  fill it in. Drilling does not replace writing the note.
- **Data** (game files, a word list, an API): fetch it; record the source in the generator's docstring.
- No source given and none obvious: ask.

One card = one fact, and the side to recall is short (a few words). A fact that needs a
paragraph is a note, not a card. Show the list of planned cards (front → answer) and get a
yes before writing more than ten.

## Code knowledge (`tech` vault)

Agreed with the user; wins over section 2 for these cards.

- Cards come from the user's mistakes in a chat quiz, not from a whole topic.
- Each card needs the user's yes.
- Knew the method, wrong result: front is an expression, back is its result.
  Could not recall the method: front is the task, back is the method.
- Claude fills in the result (verified by running it). The user words the rule;
  Claude checks it is correct and does not rewrite it.

Queue: `<topic>/ai notes.md`, section `## To cards`.

- Any chat that quizzes the user or finds a gap adds one line per gap: the fact or
  expression, and what went wrong in brackets. No card yet, no need to ask.
- When the user wants to make cards, go through the queue one line at a time: propose the
  front, get the rule in the user's words, write the card, delete the line.
  "No" deletes the line too; "later" keeps it.

## 3. The card

One note per card, named after the front. No frontmatter: the tag is the first line.

```markdown
#flashcards/<topic>/<deck>

<front: the name, the word, the question - or an image>
?
> [!card|<color>] <Front again>
> *<kind or category>*
> **<the thing to memorize>**
> <small><source text or a link to the note: [[Note#Heading]]></small>
```

A real one, `gaming/diablo4/cards/materials/Raw Primordial Dust.md`:

```markdown
#flashcards/diablo4/materials

![[2502409.png|96]]
?
> [!d4|common white] Raw Primordial Dust
> *Common Crafting Material*
> **base ingredient for most Transmutations**
> <small>A magical ingredient used in the <span class="c-important">Horadric Cube</span> for most Transmutations.</small>
<!--SR:!2026-11-05,4,270-->
```

- `?` on its own line splits front from back. Above it: only what the user sees when asked.
- Bold = the answer. Italic = category line. `<small>` = where it comes from; reference only.
- `<color>` is optional (`blue yellow red orange purple green`); use it only when colour
  carries meaning (rarity, word class). A deck may have its own callout and CSS, as Diablo has `d4`.
- An image must not give the answer away: name the file neutrally (an id, not the answer).
- `<!--SR:...-->` is the plugin's review history. Never write, edit or remove it; when
  rewriting a card, keep the line as it is.
- Language: the language of the source.
- Tag `ai` does not apply: a card note has no frontmatter. The `#flashcards/...` tag marks it.

## 4. Many cards from data: a generator

More than about ten cards from one data source: write `gen_<deck>.py` next to the deck
instead of the notes by hand. Model: `gaming/diablo4/cards/gen_d4.py` - a dict of items at
the top (the one thing the user edits), fetch, write notes, and keep the existing
`<!--SR:-->` line when a note is regenerated. Run it and check two cards.

## 5. The vault must be able to review

Check `<vault>/.obsidian/`:

- Plugin: `plugins/obsidian-spaced-repetition/` exists and `community-plugins.json` lists
  `obsidian-spaced-repetition`. If not, copy `main.js`, `manifest.json` and `styles.css`
  from `~/Documents/obsidian/gaming/.obsidian/plugins/obsidian-spaced-repetition/` (not
  `data.json`) and add the id to the list.
- Styling: `snippets/card.css` exists and `card` is in `enabledCssSnippets` of
  `appearance.json`. If not, copy `~/.claude/skills/anki/card.css`. Never overwrite a
  snippet that is already there.

Tell the user to reload Obsidian if either was added.

## 6. Report

One line per deck: how many cards, where, from which source - and any fact left out
because the source did not have it.
