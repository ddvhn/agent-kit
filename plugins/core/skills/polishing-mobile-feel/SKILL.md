---
name: polishing-mobile-feel
description: "Native feel on a phone, apps and mobile web: touch, motion, gestures, keyboard. Use when building or auditing a phone screen, or it feels wrong."
---

# Polishing how a phone app feels

A screen can be straight and still feel cheap: it answers late, moves without a reason, lets go of the finger, or gives itself away as a web page. This skill is about the hand; gaps and edges are in `laying-out-screens`, states and words in `auditing-design`. A project's own motion tokens and design system win over the numbers here.

Fix broken before unpolished: an action that fails or misleads comes before any spring.

## 1. The answer to a touch

- **Pressed is seen on touch-down**, in the next frame: a tint, or a scale of 0.95–0.98 in 100–160 ms. Nothing waits for the finger to lift to show that it was felt. Every control has a pressed look, rows and icons too.
- **The action runs on lift.** Sliding off cancels it, sliding back takes it again. A scroll that starts on a row never leaves it pressed or opens it.
- **No waiting for a second tap** where there is no double tap.
- **Input is never locked while something moves.** A tap on the next thing during a transition counts.
- **Haptics** only for a moment with meaning (a thing snapped, a hold succeeded, done, refused), in the same frame as what is seen; never on every tap.

## 2. Should it move at all?

| How often a person sees it | Motion |
| --- | --- |
| 100 times a day, or from a keyboard | none |
| Tens of times a day | barely seen: quick and small |
| Sometimes (a sheet, a toast, a page) | the standard one |
| Once or rarely (first run, all settled) | the place for delight |

Name its job in one word: answer, place (where it came from and went), state, softening a jump. No word → no motion. Numbers and text a person is reading never move for style.

| What | Time | Curve |
| --- | --- | --- |
| Press | 100–160 ms | ease-out |
| Menu, small popover | 125–250 ms | ease-out |
| Sheet, page | 200–500 ms | spring without bounce, or `cubic-bezier(0.32, 0.72, 0, 1)` |
| Moving or changing shape on screen | under 300 ms | `cubic-bezier(0.77, 0, 0.175, 1)` |
| Everything else that appears | under 300 ms | `cubic-bezier(0.23, 1, 0.32, 1)` |

- Never ease-in: it is slowest just when the person looks. Leaving is a little faster than coming.
- **Nothing grows out of zero**: from scale 0.9–0.97 and transparent. A menu grows from the control that opened it, a centered question from its center.
- **Same way in and out.** What came from the bottom leaves through the bottom, and a swipe that closes it goes that way.
- **Undo moves too.** What left with a motion (a row deleted, archived, hidden) comes back with that motion reversed, into the same place: the others make room while it opens. Undo in the middle turns it round from where it is seen. The same when the server refuses and the app puts it back.
- **One thing, one clock.** A sheet, its dim, its height, and its content finish as one; one slow part makes the whole feel broken.
- **Reduced motion**: movement becomes a short fade; feedback stays; endless loops stop. Check every path, also the way back after a drag that was let go.

## 3. What the finger holds

1. **While it is down, the thing is the finger**: 1:1, from the point where it was grabbed, with no spring or easing in between. About 10 px decide the direction; after that the axis does not change.
2. **On release physics takes over**, starting with the finger's speed. Bounce (damping about 0.8) only after a throw; a button's tap never bounces.
3. **Where it lands** is decided by distance (40–50 % of the way) **or** by speed, and the speed must point that way: a flick back cancels even past the middle. A finger that rested over 50 ms before lifting has no speed. Stops between: take the one nearest to where the throw would end.
4. **It can be caught at any moment**, and then starts from where it is seen now, not from its target. Never a fixed keyframe run on anything a finger can touch.
5. **The edge gives** (the further, the less), it is not a wall.
6. **What belongs to it follows it**: the dim and the page behind are functions of the same progress, never motions of their own.
7. **A gesture the system took away** (a call, a scroll, a second finger) returns to rest and does nothing.
8. **A sheet with a list**: pulled down at the list's top, the sheet goes; anywhere else, the list scrolls. It must close from its content, not only from its handle.
9. **A hidden gesture is never the only way**: a swipe or a long press has a visible twin.
10. **A sheet with a stop at half the screen** has rules and numbers of its own: [half-open-sheet.md](half-open-sheet.md).
11. **A row held that opens into a preview with actions** has its own behavior, springs, and a live sample: `previewing-on-long-press`.
12. **Hold to confirm** fills evenly (linear, slow) and empties fast on release.

## 4. Keyboard and fields

- The right keyboard (decimal for money, e-mail, phone), the right word on its return key, no capital or correction in codes. «Next» goes to the next field, «Done» closes or sends.
- **The focused field and the button that finishes the form stay in sight** over the keyboard. Too little room → the field and its error win. Scroll once, after the keyboard has settled, and never pull the person back.
- **The keyboard does not blink**: a wrong value, a switch of fields, or a press of the form's own button does not close and reopen it. It closes when the page that needed it goes.
- A long number (card, IBAN, big sum) is grouped while it is typed, and the caret stays where it was.
- An error keeps what was typed and stands under its field (`laying-out-screens`, rule 2).

## 5. Nothing moves by itself

A jump is a fault when nothing the person did explains it: data, a font, a banner, an error, or a late answer arrived. The worst one moves a button just before the tap.

- The final size is known before the content: bones with the real line height and the usual number of rows, fixed boxes for pictures, one line kept under a field that can fail. A late block goes where it pushes nothing: the end, or over the page.
- A button is as wide as its longest label; the spinner lies over the hidden words.
- Digits that change have equal widths (tabular figures).
- A refresh never empties a list that was there, and never moves what is being read.
- Hiding the page, fading it in, or waiting longer is not a fix.

## 6. A web page on a phone

What gives a page away, the sign first. Style sheet names are for pages made of HTML; an app that draws on a canvas (Flutter web) owns its touches and states itself, so there check the same signs, and in the host page only the rows marked ◆.

| Sign | Cure |
| --- | --- |
| A button stays «hovered» after a tap | hover styles only under `(hover: hover) and (pointer: fine)`; never guess by user agent or width |
| A gray flash on tap ◆ | `-webkit-tap-highlight-color: transparent`, where there is an own pressed look |
| The bottom button is under the browser's bar ◆ | `100dvh` for an app, `100svh` for a first screen; never `100vh` |
| The page zooms into a field ◆ | field text of at least 16 px; never forbid zoom |
| A late tap | `touch-action: manipulation`; answer on press |
| The whole page pulls or reloads ◆ | `overscroll-behavior: none` on the page (only in an app), `contain` on inner lists |
| Content stops at the notch ◆ | `viewport-fit=cover` and `env(safe-area-inset-*)`; inside another app, the insets that app gives |
| A long press selects a button's words or opens a callout ◆ | `user-select: none`, `-webkit-touch-callout: none` on controls only; addresses, sums, and errors stay selectable |
| A sideways swipe moves the page | `touch-action: pan-y` on the strip, `none` only on what takes every direction |
| The bar above has another color ◆ | `theme-color` for light and for dark, equal to the page's top; inside another app, its own call |
| A white flash before the app in dark mode ◆ | the page's first color follows the scheme, before any script |

**A messenger's web view** adds its own gestures and bars: turn off its swipe-to-close where the page scrolls or drags, use its back button and haptics, follow its theme while the app is open.

## 7. Check it

0. **Let numbers speak first** where the project has the checks (Flutter: `feel_check.dart` of `writing-widget-tests`): the time to the pressed look, a caught and thrown sheet, what a late banner pushes.
1. **Frames**: record each opening, closing, press, and drag at 20–40 ms a frame, and play slowly. Look for a jump in the first and last frame, two parts out of step, words that double. Each removal **with its undo**: the way back is filmed as well, pressed after the end and in the middle.
2. **Interrupt everything**: tap again in the middle, back in the middle, catch it, throw it back, a second finger, turn the phone.
3. **Slow**: processor ÷ 4, slow network, cold cache. Then the worst data: `auditing-design` → `worst-case.md`.
4. **A weak phone first.** A blur, a big shadow, or a clip that moves costs frames; drop it before dropping smoothness.
5. **Say what only a phone can tell**: an emulated phone does not show the real keyboard, sticky hover, the page's rubber band, insets, haptics, or the speed of drawing. List these apart, as not verified, with the one action that checks each.

Report as `auditing-design` ranks, one row each: what the finger does → what is seen → the cure with its number. Severity: an action lost, done twice, or done to the wrong thing is P0; a gesture that lets go, a jump under the finger, a covered button, or a control without an answer is P1; a wrong curve or time is P2.

## Gotchas

- «Smooth» on the developer's machine says nothing: warm cache, strong processor, mouse.
- Most «it lags» is a late pressed look, not a low frame rate.
- Adding motion to make polish visible is the commonest mistake; removing it is often the fix.

## Sources

Rules in our own words, after reading: [Emil Kowalski's skills](https://github.com/emilkowalski/skills) (`mobile-native`, `gestures`, `apple-design`, `emil-design-eng`, `fix-layout-shift`; MIT, read at f5ea3bc, 2027-01-01), and through them Apple's [Designing Fluid Interfaces](https://developer.apple.com/videos/play/wwdc2018/803/).
