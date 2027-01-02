---
name: polishing-web-interfaces
description: "Polish of a desktop web page: hover, focus, overlays, widths, surfaces, generic AI look. Use when building or auditing a web page or admin."
---

# Polishing web interfaces

For a browser with a mouse and a keyboard: a product, an admin, a landing page. On a phone, also `polishing-mobile-feel`; gaps and edges: `laying-out-screens`; states, words, ranking: `auditing-design`. The project's design system and its deliberate habits win: «I would do it otherwise» is not a finding, the same detail done in two ways is.

The bar for a tool is **earned familiarity**: a person who knows such products trusts it at once and never stops at an odd control. Surprise belongs to a landing page.

## 1. Mouse and keyboard

- Every control has all its looks: rest, hover, pressed, focus, disabled, busy, and chosen where it can be. Half of them is unfinished.
- **Hover** answers within 150 ms, moves nothing around it (no new border, no bolder word), and is never the only way to an action.
- **Focus** is visible from the keyboard (`:focus-visible`), at least 3:1, never removed without a better one. Tab goes in the order of sight. A dialog takes the focus, holds it, closes on Escape, and returns it to what opened it.
- Enter sends a form, arrows move inside menus, tabs, and lists. What the keyboard starts does not animate.
- The cursor tells the truth: a hand on links and buttons, a text cursor on text, «not allowed» only with a reason near.
- Links are links: middle click, «open in a new tab», and Back work; filters and tabs worth sharing live in the address.
- A closed thing that is still on the page cannot be clicked or tabbed into.

## 2. Overlays

- First ask whether it can be done in place. A dialog is for a short task that needs protection or an interruption.
- A menu grows from its control, stays inside the window, and is not cut by a parent that hides its overflow.
- Scrolling inside an overlay never moves the page behind (`overscroll-behavior: contain`), and the page does not jump when its scrollbar goes (`scrollbar-gutter: stable`).
- After the first tooltip in a row of icons the next ones come at once.

## 3. Widths

- Walk 320, 390, 768, 1024, 1440, and very wide, and drag between them: nothing overflows, nothing jumps. The structure changes (a side bar folds, a table becomes rows), not only the sizes.
- Zoom 200 % and a bigger root font: boxes grow with the words.
- Reading text 65–75 characters a line; tables may be wider. Wide screens get a limit or a second column, not stretched rows.
- In a flexible row the text may shrink (`min-width: 0`), pictures, badges, and actions may not (`flex-shrink: 0`).

## 4. Surfaces, type, icons

- **Nested corners**: outer radius = inner radius + the padding between them, up to a padding of 24. The same radius on both looks swollen.
- **Depth is said once**: a border or a shadow, not both. Shadows are soft, go down, and have several weak layers; in dark mode a thin light edge does the work.
- **Gray text never on a colored ground**: take a shade of that color, and measure the contrast (4.5:1 words, 3:1 large words, icons, and field borders).
- **One family, few sizes** with a clear step (1.125–1.25), fixed in a tool, not fluid. Large headings a little tighter (down to −0.02em), text at 0.
- **Numbers in columns or that change** have tabular figures. Headings wrap evenly (`text-wrap: balance`); no single word left alone.
- **One icon set**, one line weight, close to the weight of the words beside it (1.5 px at regular, 2 at semibold), sized with them. Filled means chosen, outlined not. No letters or emoji as icons.
- **Optical center**: a play triangle or an arrow is moved by eye toward its point; the side of a button with an icon has 2 less padding.
- **Browser parts** too: selection, caret, scrollbar, autofill, and `color-scheme` match the theme.

## 5. Signs of a design nobody chose

Each is fine when the brief asks for it. Unchosen, rewrite it:

- the same card of icon, heading, and two lines, three in a row; cards inside cards;
- a huge number with a small label as decoration; rings and sparklines without a question they answer;
- a small label in capitals over every heading; numbered sections without an order;
- gradient text, glass and glow for beauty, a colored bar down one side of a card;
- everything centered, everything rounded, one gray for all words;
- every section sliding in on scroll; a show before a tool can be used;
- general words («Seamless», «Powerful») instead of what the thing does.

Test: cover the name. Could it be any other product's page?

## 6. Motion on the web

When and how long: `polishing-mobile-feel` → 2. Besides:

- Name what changes; never `transition: all`. Move with `transform` and `opacity`; a width, height, or margin that animates pushes its neighbors.
- What can be reversed in the middle is a transition or a spring, not keyframes.
- What was removed with a motion comes back by undo with the reverse one, into the same place.
- `prefers-reduced-motion` ships in the same change.

## 7. Check it

1. Every state of every control, in light and dark, by mouse and then by keyboard only.
2. All widths of section 3, then zoom.
3. Slow network, cold cache: what jumped (`polishing-mobile-feel` → 5), and the browser's layout-shift record. It does not see `transform` or a box that only grows: look too.
4. The worst data: `auditing-design` → `worst-case.md`.
5. A change is judged by its removed lines as well: a lost label, focus ring, or reduced-motion branch is a regression although nothing looks wrong.

Report by `auditing-design` → Rank. An action out of reach of the keyboard or cut off is P1, or P0 when it blocks a job; a polish value is P2 and never goes before a broken interaction.

## Gotchas

- A detector or linter that finds nothing proves no quality; look at the screen.
- Polish is not a redesign. If the idea is wrong, say so and propose another instead of slipping it in.

## Sources

Rules in our own words, after reading: [Impeccable](https://github.com/pbakaus/impeccable) by Paul Bakaus (Apache 2.0, read at b6ac55d), [Jakub Krehel's skills](https://github.com/jakubkrehel/skills) (`better-ui`, `interface-review`; MIT, e52d6b0), [Emil Kowalski's skills](https://github.com/emilkowalski/skills) (MIT, f5ea3bc), all 2027-01-01.
