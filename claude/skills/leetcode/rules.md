# leetcode: shared rules

The user solves problems themselves. They can find the approach; what they lack is
knowing which tools Java has. So these skills say that a hammer exists, never which
tool this problem needs or how to solve it. `teacher` explains Java themes openly, but
stays away from the problems.

## Themes

Toolboxes are split by Java theme, not by LeetCode section, so each tool is written
down once. One folder per theme in `~/Documents/obsidian/tech/java/`:

| Theme | Holds |
|---|---|
| `Strings` | String, StringBuilder, char arithmetic |
| `Regex` | Pattern, Matcher, regex syntax |
| `Arrays` | the `Arrays` class, 2D arrays, copying |
| `Collections` | List, Map, Set, Deque, PriorityQueue, TreeMap |
| `Sorting` | Comparator, `Map.Entry` comparators, `sort` variants |
| `Streams` | stream sources, intermediate and terminal operations, collectors |
| `Math and bits` | Integer and Math helpers, bit operations |
| `Big O` | counting steps, reading the constraints, cost of common operations |

`Big O` belongs to every section, so the table below does not list it. Its toolbox is
split by rule and by kind of operation, not by class.

These folders may be created without asking. A theme outside the list: ask first.

LeetCode / NeetCode section to themes:

| Section | Themes |
|---|---|
| Arrays & Hashing | Arrays, Collections, Sorting |
| Two Pointers, Sliding Window | Arrays, Strings, Collections |
| Stack, Linked List, Trees, Graphs | Collections |
| Binary Search, Intervals, Greedy | Arrays, Sorting |
| Heap / Priority Queue | Collections, Sorting |
| Backtracking, Dynamic Programming | Arrays, Collections |
| Math & Geometry, Bit Manipulation | Math and bits |

A whole section may be mapped; a single problem never is (that would name its tools).

## Files

In a theme folder Claude writes two files and nothing else:

- `ai toolbox.md` - what tools exist (the `toolbox` skill; the others add to it).
- `ai notes.md` - the study log of the theme (`tags: [ai]`, `topic: java/<theme>`,
  `updated`). Create it, or a missing section, when needed:
  - `## Plan` - steps of the theme as checkboxes, ticked when learned (`teacher`).
  - `## Solid` - what the user has shown they know, in their words (`teacher`).
  - `## To cards` - the queue of things to turn into flashcards, in the format the
    `anki` skill gives for it. `review` and `tutor` append here and nowhere else.
  - `## Log` - one line per lesson: `- YYYY-MM-DD: <steps>, <main gap>` (`teacher`).

Problems live in `~/Documents/obsidian/tech/java/LeetNeetCode problems/`: one folder per
problem, named by its title (`Longest Consecutive Sequence/`). In a problem folder:

- `<problem-slug>.java` - the user's full solution, always present: plain code copied
  unchanged from `~/.local/share/nvim/leetcode/` under the same file name (`review`,
  `tutor`). No marks or added comments.
- `<Problem> solution.md` - the same code in one `java` block, so it can be read in
  Obsidian, which does not open `.java`. Frontmatter (`tags: [ai]`,
  `topic: leetcode/solution`, `updated`) and the block, nothing else. Written and
  refreshed together with the `.java` file.
- `<Problem> review.md` - the review of the solved problem, with the code (`review`).
- `<Problem> tutor report.md` - the report of a tutor session, ending with the
  solution marked by who wrote what (`tutor`).
- `<Problem>.md` - the user's own note, when they wrote one: read, never edit.

Nothing else goes into a problem folder, and no problem file lives outside one.
Beside the folders Claude keeps one file: `ai notes.md`, the list of problems solved
with a hint (`tutor`).

Every other note in `tech/java/` is the user's own: read, never edit.

## The toolbox note

```markdown
---
tags: [ai]
topic: java/<theme>
updated: YYYY-MM-DD
---

# <Theme>: toolbox

## Classes
- `Comparator`: an ordering you build and pass to a sort
- `Map.Entry`: one key-value pair of a map, with ready comparators

## Comparator
- `Comparator.comparing(keyFn)`: comparator by a field
- `.thenComparing(...)`: second criterion on ties

## Map.Entry
- `Map.Entry.comparingByValue()` / `comparingByKey()`: ready comparators for entries
```

- Always in English, whatever the language of the chat.
- By class: first `## Classes`, every class of the theme with one line on what it is,
  then one section per class with its useful API, in the same order.
- One line per tool: the call, then what it does. No examples, no advice on when to use it.
- Only what really shows up in interview problems: 30-50 lines per theme, not the Javadoc.
- A tool lives in one theme. Before adding, check the other toolboxes for it.
- Not certain of a name or signature: check it in `jshell` before writing.
