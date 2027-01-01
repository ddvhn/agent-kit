---
name: laying-out-screens
description: "Grid, spacing, alignment, text bound to its field, and how to measure them. Use when designing, building, or reviewing any screen or form, or fixing a gap."
---

# Laying out screens

A screen looks careless when its gaps and edges are chosen one by one, even if every single one looks fine. Choose a small system first, then build and check every screen against it. Numbers here are the defaults for a phone; a project's own design system wins where it differs, but it must answer the same questions.

## 1. Set the system before the first screen

Write it into the project's design system (UI skill or design doc) and its tokens. Missing in the project → that is the first task, before any new screen.

- **Steps**: one short scale on a 4 px grid, each step with one job. Nothing between two things uses another number.

| Step | Job |
| --- | --- |
| 4 | two lines of one fact |
| 8 | words and the box they are about: a label and its field, a heading and its card, a field and its error |
| 12 | inside a row: top and bottom padding, picture to words, chip to chip |
| 16 | screen edge, side padding of a card, box to box, button to button |
| 24 | section to section |
| 32 | the end of a page |

- **Keylines**: at most three left edges for everything that is not centered, for example 16 (boxes), 32 (words inside a card, and words about a card), 88 (words after a leading picture). The right edge mirrors them. A new edge needs a reason.
- **One size per role**: one leading picture size, one height for a one-line row and one for a two-line row, one size for buttons and inputs that stand in a row, one page-title size.

## 2. Rules

1. **Outer gap ≥ inner gap**, on every level and on the same axis: the space around a thing is never smaller than the space inside it. Two cards with a padding of 16 stand at least 16 apart; a chip padded 12 stands at least 12 from the next; a window and its menu stand at least their padding apart. Gaps only grow on the way out: inside a row < row to row < card to card < section to section. Exempt: a word and its own box, parts of one control (segments in a track).
2. **A word stands closer to its own thing than to anything else**, at least twice: the label 8 above its field and 24 below the previous one. An error or a hint is under its field, on the field's text line. A filled field still says what it is: a placeholder that vanishes is not a label.
3. **Same role, same edge.** Words that start a row, a note, and a heading share a keyline; sums, arrows, and switches end on one right line; a divider starts where the words start. Aligned things read as related, indented ones as subordinate, so an accidental indent tells a lie.
4. **Centered only** a block under a picture or a big mark, a sheet's title, the word inside a button, and a service line that stands alone at the very bottom (rule 15). Everything else starts on a keyline. Never a centered form, note, or list action.
5. **Things in one line share a center or a baseline**: a title and the buttons beside it, an icon and its text, an amount and its currency sign. Align what is drawn, not the boxes: an icon's empty margin counts.
6. **Targets**: every control answers on at least 44 × 44 (48 × 48 on Material). A main control in a bar is also drawn that big; a bigger hit area may reach into a gap but never over another control.
7. **A text field holds text**, nothing that looks like a button: no arrow, no unexplained icon. What fills it stands beside or under it, with a word on it.
8. **One fact, one place.** A row is a label on the left, one short value on the right, and at most one quiet line under them saying only what the value does not. The same fact in three places or four styles in one row is a defect.
9. **Color has one job**: the accent marks what can be pressed, never a value; red marks what is destructive and what is wrong. **Destructive** is every action that takes something away from a person, also when it can be undone or asks first: delete, disable or close an account, leave, remove a person, reset a link, disconnect, discard what was typed. It is red from the first place it is seen (the row or button that opens it, not only the confirmation), stands last, and is apart from ordinary rows. Archiving, signing out, and «cancel» that loses nothing are not destructive. What can't be pressed never has the shape of a button: a one-line note or an empty state is plain text on the text edge, with no fill and no pill; and what can be pressed never looks like plain text or like a disabled control.
10. **One way to one action on a screen**: two buttons for the same thing confuse unless one appears only when the other is out of sight. What people look for (settings, archive, delete) is visible where they expect it, not behind a decoration.
11. **No empty frames**: a card, a window, or a page ends one step after its last content; an empty footer, a loader's place, or a hidden row leaves no strip.
12. **A thing lifted over the page is isolated**: a preview, a menu, or a sheet dims what is behind it enough that the eye goes to it, in dark mode too (there dimming needs more, or an edge). Blur only what stands still.
13. **Large text and narrow screens keep the keylines**: only the middle stretches; what stood at a row's end goes under its words, on the same line. Heights are minimums.

14. **No text nobody needs now.** A line of explanation stays only if without it the person would do the wrong thing at this moment; else it goes, or moves to the step where it matters (the confirmation, the error, the next screen). How the product works inside, what it does not ask for, and a hint about another screen's action are never on the page. Test: cover the line; if nobody would act differently, delete it.
15. **Service information is at the very bottom**: version, build, legal small print stand alone as the last line, pinned to the bottom of a page that is shorter than the screen, quiet, never between content; centered.
16. **What is entered looks different from what is being entered.** A name or tag typed into a field becomes an item with its own way to remove it as soon as the field is left, by Enter, by its add button, or by going elsewhere; what counts in a total never sits in a field that looks like an item.
17. **Every full page scrolls the same way**, also with little on it: on iOS it gives under the finger and springs back. One shared scroll behavior, held by a test over all pages.
18. **Bars drawn by the host** (a system or a messenger's own button bar) have gaps you cannot change: give the bar the page's color, with no line between them, so that its edge is not seen.

## 3. Build

- Tokens only; a literal number in a padding or gap is a finding.
- A component never sets its own outer margin: the parent puts one step between its children. This is what stops gaps from adding up by accident.
- One shared widget per kind of row, heading, note, and frame. A screen that passes its own inset to a shared widget is a finding.
- The same wrong gap on several screens is fixed once, in the shared widget.

## 4. Measure it

The eye forgives 6 px and the next person does not. A screen is "aligned" only with numbers, taken from the built screen (or the mockup), not from the code.

1. **Collect** the rectangles of everything drawn: text by its ink or line box, boxes by their edge, controls by both the drawn size and the hit area. Web page or mockup: `getBoundingClientRect` of elements and of text ranges. What the host draws (a bar, a button, the keyboard) is drawn in the measured picture at its real size, or nobody sees how the page meets it. Flutter: walk the render tree in a widget test (`localToGlobal` of paragraphs, decorated boxes, and semantics nodes with a tap action); mind transforms and lists that scroll.
2. **Left edges**: list every distinct x of left-aligned text and boxes with its count. More than the keylines (± 1) → findings; each stray x names its widget.
3. **Gaps**: for neighbors on one axis, the space between them, text to text or box to box. Not on the scale → finding. Smaller than the padding of either box → finding (rule 1). A label nearer to the neighbor than to its own field → finding (rule 2).
4. **Centers**: things in one line, difference of centers or baselines ≤ 1.
5. **Targets**: every control under 44 × 44, and every pair of overlapping hit areas.
6. **Actions and words**: list every control with its color, and every explaining line. A destructive one that is not red, or a line that fails rule 14 → finding.
7. **Several widths and both ends of the text scale**: the narrowest width and a common one, text × 1 and × 2, the longest language.

Report it as a table: screen, what, measured, expected. A pass over many screens starts with the list of distinct edges and gaps of **all** of them together: 20 gap values and 7 edges is one finding about the missing system, and shared widgets fix most of it. Once the system stands, keep the check as a test over the screens that goldens or snapshots already cover, so that a stray number fails by itself (Flutter: `layout_check.dart` of `writing-widget-tests`).

## 5. Severity

- **P1** (major): a broken system or a broken binding. Edges or gaps without a system on a screen; outer gap smaller than inner; a label that seems to belong to the neighbor; a control under the minimum; things in one line visibly off; a destructive action that is not red. Users read it as "unfinished", and it is never a batch of polish for later.
- **P2** (minor): one stray value on one screen that changes neither reading nor grouping.

## Gotchas

- A golden proves that the picture equals the saved picture, not that it is straight. Review rounds that compare code with code never see a misaligned screen.
- A reviewer shown one screen at a time calls each fine; put the screens side by side and compare the same element.
- "Inside 18, outside 8" usually comes from a component with its own outer margin, or from a hit area that was counted as a gap.
- Shrinking a box to fix a crowded row breaks its target; take space from the middle instead.
- Fixing one gap by eye moves the problem one element down: measure the whole column after the change.

## Sources

[Apple HIG: Layout](https://developer.apple.com/design/human-interface-guidelines/layout) (alignment shows relation, grouping by space), [Nielsen Norman Group: white space in forms](https://www.nngroup.com/articles/form-design-white-space/) (a label next to its own field, more space between groups than inside), [Cieden: spacing best practices](https://cieden.com/book/sub-atomic/spacing/spacing-best-practices) (internal ≤ external, 4 and 8 px grid).
