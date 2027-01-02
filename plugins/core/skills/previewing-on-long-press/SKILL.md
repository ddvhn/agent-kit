---
name: previewing-on-long-press
description: "Long-press preview of a row: page in a window, actions, drag, timings. Use when designing or building a preview, peek, or context menu."
---

# A preview by a long press

A row held opens into a window with the top of its own page, and the actions for it stand under the window. The finger can slide on to an action in the same touch, a tap on the window opens the whole page, anything else puts it back into the row. It saves a trip: look, or do one thing, without leaving the list.

The numbers are a set that was tuned in a real app on an iPhone and works together; take them whole, then change one at a time. The project's own colors, type, and steps win (`laying-out-screens`); touch and motion in general are in `polishing-mobile-feel`.

**Feel it first**: [demo.html](demo.html) runs all of this in a browser (touch, mouse, keyboard, a switch for slow motion). Copy its script into a mockup, and compare the built app with it side by side.

## 1. Is it the right thing here?

- **Yes** for rows and cards that open a page a person often only glances at, or on which they do one of 1–4 frequent things.
- **No** where a long press already means something (selecting several, dragging to reorder, selecting text): one meaning per item. On Android a long press in a list often selects; a list with selection keeps it.
- **Everywhere or nowhere**: all rows of one kind have it, in every list.
- **Never the only way.** Each action is on the page too; the preview is a shortcut nobody has to find.
- A fully native iOS screen uses the system's context menu with a preview, and its motion; this set is for apps that draw their own: Flutter on iOS and Android, the web, a messenger's web view.

## 2. What is on the screen

| Part | Value |
| --- | --- |
| Window | 90 % of the screen's width, as high as its content, at most 56 % of the screen's height; corners 26 |
| In it | the top of the **real page** at scale 0.9, from about 16 above its first line (the bar over it is cut off); what the row already said is there in the first frame |
| A longer page | the last 56 px fade into the page's own color: «it goes on». A short page ends 16 under its last thing, with no fade and no empty strip |
| Place | top about 24 over the row's top, moved so that window and actions fit with at least 24 to the safe area on both sides |
| Actions | 24 under the window, on its left edge, 264 wide (up to 1.5 × with large text); corners 20; a row at least 52 high, icon 24, words from 52 |
| No room | the window gives way down to 160 high, then the actions scroll |
| Behind | black at 50 %, 65 % in the dark theme, no blur. In the dark the window also has a 1 px edge of 18 % white, and the actions a lighter ground than the page |

**The actions**: 1–4, the most frequent first, a verb and an icon each. What destroys is last, red, after a full-width line. What this person may never do is left out, not greyed. What only waits for the network stays, greyed, with «Needs network» under it. No title and no explanation.

**Nothing in the window looks pressable**: the page's buttons are hidden there. Best they stand in the page's top bar or at its bottom, which the window cuts off; one in the middle keeps its room empty, and that is a hole.

## 3. From the finger down to open

| Time | What happens |
| --- | --- |
| 0 | the normal pressed look. It can still be a tap, a scroll, or a swipe |
| 80 ms | the row starts to give way: scale 1 → 0.965 in 320 ms, ease-out. A quick tap or a scroll never shows it |
| 150 ms | the page begins to read what it shows, unseen. By then a scroll has moved and called it off |
| **420 ms** | it opens, **while the finger is still down**: a medium haptic in the same frame. From here on it is no tap and no scroll |
| + 145 ms | the window has gone 90 % of its way |
| + 180 ms | it is 4 px from its place, and the actions come in theirs: 220 ms, from 0.92 of their size, from their top left corner; seen through only from 30 to 60 % of that time, or their words and those under them are read at once |
| + 250 ms | the window is 3 % too far and comes back: the only bounce, in its place only. Never in height: a window taller than its content shows a strip or light corners under it |

- **Called off** by more than 8 px of movement before 420 ms, by a second finger, by a lift, or when the system takes the touch. The row then returns as from any press.
- **One shape from row to window**: it starts as the row is seen at that moment, a little shrunk, with the row's corners. The row's place in the list is empty meanwhile (its height stays), so there is never a second copy.
- **Two texts never overlap**: the row's words are gone in the first quarter of the way, over the row's color; that color is gone by 45 %, and only then is the page read.
- The dim is a function of the same way, and whole at half of it.
- **One motion, not three.** A window that lands with placeholders, then gets its text, then moves to make room for the actions reads as a twitch, however smooth each step is. So:
  - **read while the finger still holds**: start at 150 ms, which leaves 270 ms before anything is seen. Called off, it is dropped; a tap hands it on to the page, or everything is asked twice;
  - the window goes **once to its final height and place**, with the room for the actions counted in before it starts: for the most there can be, while it is not known which ones;
  - the words the row already said are there in the first frame, with no placeholder under them that fades away.
- **The data is late all the same**: it still opens at 420 ms. What is missing keeps its room, in the size the row makes likely, and comes in its place. A new height is taken without a motion only in the first fifth of the way, where nobody sees it. The actions come all at once, when it is known which ones there are: one that comes late moves the others under the finger.

## 4. While it is open

**The finger that opened it only chooses.** The window stands still under it, however far it goes. It needs 10 px to count as moving. On an action: a light tick, and the action is marked (8 % black or white); off it the mark goes. Lifted on a marked action → it runs. Lifted anywhere else → the preview stays open. This finger never closes or drags anything: on the way down to the actions a window that follows looks like a mistake.

**A new touch may pull the window**, from the window or the dim, not from the actions. It gives way after 8 px, harder the further it goes, and never leaves the screen:

`offset = L × (1 − 1 / (1 + c × d / L))`, where d is the way of the finger

| Way | c | L | finger 50 / 100 / 200 |
| --- | --- | --- | --- |
| down | 0.8 | 240 | 34 / 60 / 96 |
| up | 0.55 | 72 | 20 / 31 / 44 |
| sideways | 0.55 | 32 | 15 / 20 / 25 |

- The window shrinks by up to 3 % on its way to the closing line; the page inside keeps its size.
- The actions go 0.8 of the window's way, a little later (spring); the gap never gets under 12.
- **Closing line: the window 64 down** (the finger about 110). There: a tick, and the actions fade, so it is seen that letting go closes. Back above 48: a tick, and they return. The gap between 64 and 48 stops the blinking.
- **Let go** under the line, or thrown down (over 450 px/s after 40 px, more down than sideways) → it closes from where it is. A finger going up (over 100 px/s) keeps it. Otherwise it swings back to its place with the finger's speed (at most 1,200 px/s). It can be caught on its way.
- A second finger is not heard; a touch the system took away springs back and closes nothing.

## 5. The four ways out

| What the person does | What follows |
| --- | --- |
| Taps the window | it **grows into that same page**: nothing is read or built again, the scroll is at the top. The actions go in 140 ms, the page's buttons come in 150 ms |
| Chooses an action | everything fades in 140 ms, and what the action opens comes over the list. While the answer is awaited, the row has a spinner at its end |
| Taps beside it, Back, Escape, pulls it down | it goes back into the row **as it is now**, faster than it came, with no bounce |
| The row is gone (deleted, filtered, scrolled away) | it fades where it stands, 140 ms |

**On the way back it folds first**: with `t` the part of the way still left, its height over the row's is `(max(0, t − 0.3) / 0.7)^1.5` of what it was, so it is as low as the row after 70 % of the way. Otherwise the row's color fills a tall empty card. The color covers the page from `t` = 0.64 to 0.50, the row's words come from 0.52 to 0.30: two texts are never seen together. In the frame the window is gone the row is in its place, and gives way once by about 1 %: it landed.

An action is not run twice by a double tap, and nothing is heard once the preview has begun to leave.

## 6. The springs

Mass 1. A spring and not a time with a curve: it is interrupted all the time and has to go on from its speed.

| Motion | Stiffness / damping | 90 % of the way | At rest |
| --- | --- | --- | --- |
| Row → window | 361 / 28 (3 % too far) | 145 ms | 375 ms |
| Window → page | 361 / 38 (no bounce; ended at 98.5 %) | 205 ms | 325 ms |
| Window → row | 484 / 44 (no bounce) | 175 ms | 340 ms |
| Pulled window let go | 300 / 20 (11 % too far) | 130 ms | 530 ms |
| Actions after a pulled window | 220 / 22 | 185 ms | 480 ms |
| The row landing | 600 / 30, from a speed of −0.5 a second | | |

Corners on the way to the whole page: 26 → 44 by 30 % of it, → 0 in the last 8 %.

## 7. Without a finger, without motion

- **Mouse**: a right click opens it at once; nothing looks marked until the pointer moves on to it. **Keyboard**: the menu key or Shift+F10; focus on the first action, Escape puts it back on the row.
- **Screen reader**: the row has a named action «Preview»; inside, the order is window (a button «Open»), actions, «Close». The page in the window is not read out.
- **Reduced motion**: no growing, no swing. Window and dim fade in place in 150 ms; the actions go stiffly with a pulled window, and it returns in 150 ms. The same actions and closing line.
- Large text: the actions get wider and wrap; they never shorten to «…».

## 8. Build it so that it stays smooth

- **The page is laid out once, at its full size**, and only a window over it moves: clip, place, one scale that stays the same from row to window. No layout, no reading, no new text size in any frame of the way: while it grows to the page, scale the finished picture of it, not its letters.
- No blur and no large soft shadow on what moves. One equal radius for all corners.
- The row is recorded as a picture at 420 ms, not drawn anew in every frame.
- What the server answers during the way is shown after it.
- **The same route as a tap**, which starts as a preview: back, deep links, and analytics need no second page.
- **Only inside another app's web view**: its bars do not dim by themselves: tell the host the dimmed color once as the dim begins, and the old one once as it begins to go; it fades by itself. The app's own fixed button there must not repeat an action of the preview: no words, and the color of its bar, so that no grey pill is left; keep its height, or the page jumps. A bar that stays light may show the app's background and not its own color: Telegram for iOS does so under its glass buttons (read in its source, not yet seen on a phone). Dim both colors, `setBottomBarColor` and `setBackgroundColor`.

**In a Flutter app on the phone** sections 1–7 and the rules above hold as they are: the web is not needed for any of them. [hold_preview.dart](hold_preview.dart) is the whole of it in one file without other packages: copy it and give it the project's look. What differs there:

| What | In a phone app |
| --- | --- |
| Haptics | `HapticFeedback`. Opening: iOS `mediumImpact`; Android `vibrate`, which there is the system's own long-press feedback (`mediumImpact` is only a key tap there, and `vibrate` on iOS is a long buzz). Actions and the closing line: `selectionClick` on both |
| Hold | a recognizer of its own with 420 ms and 8 px; Flutter's default is a fixed 500 ms and does not read the phone's touch-and-hold setting. Once it has won, the list cannot scroll: no `touchmove` or click to swallow |
| Back | Android's button or gesture closes the preview, not the page under it: an entry of the overlay with a `LocalHistoryEntry` on the page under it does that, and keeps the iOS swipe from the left edge off meanwhile. Grown, the same page moves by its `GlobalKey` into an ordinary route that comes with no motion, and has the platform's own way back |
| The finger | `Navigator.push` cancels every touch, also the one that holds the row: then it can't slide to an action. Open an overlay entry instead |
| Safe areas | «24 to the safe area» is counted from `MediaQuery.viewPaddingOf` (notch, home indicator, Android's bars), read on opening: under a `SafeArea` it is already 0. The dim goes under the system's bars; on a light page turn their icons light with it |
| Put away | a call or the app switcher cancels the touch: nothing is chosen, nothing closes |
| Ready-made | `CupertinoContextMenu` opens after 800 ms and shows the held widget enlarged, not its page; take it only if that is enough |

**On the web only** (a messenger's web view too) three things break it at once:

| Sign | Cure |
| --- | --- |
| The system's menu, a callout, or selected text comes instead | `-webkit-touch-callout: none` and `user-select: none` on the row, and `preventDefault` on `contextmenu` |
| The slide to an action scrolls the list and ends the touch | a `touchmove` listener with `passive: false`, **there before the touch begins**, that calls `preventDefault` once it is open |
| It closes the moment the finger lifts | the browser sends a click after the hold: swallow that one click |

## 9. Check it

Frame by frame at 20–40 ms, slowed down, light and dark, then on a phone:

1. A tap of 300 ms opens the page; a hold of 420 ms the preview, once; 9 px of movement before that scrolls.
2. Hold and, without lifting, go 200 px down on to an action: the window has moved 0 px, one tick for each action entered, lifted → that action once.
3. Hold and lift at once: it stays open, nothing was chosen.
4. New touch, 100 px down: the window is at 60. Let go at 63 → back; at 65 → closed. Thrown after 40 px → closed.
5. First and last row, one action and four, a page shorter than the window and a very long one, text × 2 on a 360-wide screen: everything stays 24 inside, nothing overflows.
6. Open and close, at the full frame rate, also for an item with nothing in it: the window's height and place change once, no frame with two copies of the row, none with two texts over each other, no tall empty card, no light corner under the content, no jump in the first or last frame, no empty row after it landed.
7. Interrupt: back during the opening, a tap during the swing, the row deleted while it is open, the network lost.
8. Slow page: the window opens in time, and nothing under the finger moves when the data comes.

Only a phone can tell: the haptics, the speed of drawing, and whether 420 ms feels right to this app's people. Offer 350–500 ms, never under 300 (taps become previews); follow the system's touch-and-hold setting where the platform gives it.

## Gotchas

- The actions stand in their final place from their first frame and never ride on the window's edge. They take a touch only once they are seen, or the finger that only waits presses one.
- On lift, run only the action that was **seen marked**, not whatever has just come under the finger.
- A list refreshed meanwhile builds the row again: find it by its id when going back, not by the old widget.
- Buttons hidden in the window leave holes as it grows: fade them in from the start of the growth, in their own places.
- A page that ends with its own ground shows light corners under it when its window swings in height too. If yours does, end it 3 % higher.
- The row's picture must keep the row's own look (faded, archived, tinted), or it flashes in the first frame.
- Film more than one row: the first and the last, a page with nothing, a little, and a lot, and a slow answer. Each has its own fault.

## Sources

The numbers come from a real app, tuned on an iPhone inside a web view; an app built for iOS or Android, and Android as such, were not measured. The Flutter facts are from the source of 3.47. Checked against Apple's [Context menus](https://developer.apple.com/design/human-interface-guidelines/context-menus) (few and relevant items, each also in the main interface, unavailable ones hidden, destructive last) and Android's [ViewConfiguration](https://developer.android.com/reference/android/view/ViewConfiguration) (long press and touch slop). The window standing still under the opening finger is our own decision.
