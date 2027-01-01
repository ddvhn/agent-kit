# A sheet that stands halfway

For content that is looked at beside the page it came from: a list of steps, a picker, details of something on a map. It opens to the half, can be moved to and fro, and the page behind stays readable. A short question, a form with a keyboard, and a sheet lower than half the screen do not need it: one stop, their own height.

## How it feels

- **It rests in three places**: full (just under the status bar), half (its top at about half the height of the screen), gone. Nothing in between: wherever it is let go, it finishes on its own.
- **It weighs something but never resists**: between the stops it follows the finger 1:1, in both directions, as often as one likes, also when the finger stops, waits, and turns back. There is no «click» at a stop while the finger is down. Past the full stop it gives a little (the further, the less).
- **On release it swings to its stop**: fast at first, then softly, with no visible bounce.

## The numbers

Measured frame by frame on an iPhone (a system sheet, 956 pt high screen, 60 frames a second):

| What | Seen |
| --- | --- |
| Half stop | top at 47 % of the screen from above; 8 pt air at the sides, all corners round |
| Full stop | top at about 7 %; edge to edge |
| Let go 45 under the half stop, at rest | back in about 0.5 s, half of the way in the first 0.2 s, no overshoot |
| Let go 130 above the half stop | back to half in 0.45 s, no overshoot |
| Thrown up from half, about 2,700 pt/s | goes on at that speed, 250 pt in 6 frames |
| From full down to half | 0.45 s, 2 % too far, back within 0.15 s |
| Pulled 145 under half, held, pushed up again | stays with the finger the whole way, nothing closes while it is held |

## How to build it

1. **One number drives all**: the top of the sheet. The finger sets it directly; on release a **spring** takes it over with the finger's speed. The dim behind is a function of the same number.
2. **Where it goes**: `landing = top + speed × 0.15 s`, then the nearest stop to the landing. So a slow release takes the nearest stop, and a throw the next one in its direction; a hard throw down from full may pass half and close. Under about 50 pt/s, or after the finger rested 50 ms, the speed is 0.
3. **The spring**: damping ratio 0.9–1, settling in 0.4–0.5 s (stiffness about 200 at mass 1). Never a fixed time and curve: it forgets the speed.
4. **Caught in flight** it stops under the finger and goes on from there.
5. **The list inside**: at half it scrolls by itself. Pulled down at its very top, it hands the finger to the sheet in the same gesture; a pull by the head always moves the sheet.
6. **Closing** only by letting go low or by a throw down, never while it is held. What would lose typed work asks first, and the sheet returns to its stop.
7. **Cheap to draw**: the sheet is painted once and only moved; its height does not change with every frame, no blur behind it while it moves.
8. **Without the gesture** everything works too: a close button, a tap on the dim, and a visible way to full height (a tap on the handle). Reduced motion: it goes to its stop with a short fade.

Flutter: an unbounded `AnimationController` with a `SpringSimulation(spring, top, stop, speed)`. `DraggableScrollableSheet(snap: true)` runs to its stop at an even speed, without a spring, and lays the sheet out anew with every frame.

## Check

- `findSheetFaults` and `restsAfter` of `feel_check.dart` (Flutter: `writing-widget-tests` → Numbers beside the goldens): from half, let go 40 under and over it → half; thrown up → full; thrown down → gone; caught in flight → no jump.
- On a phone: to and fro ten times without lifting the finger, then let go in the middle; the first frames after the release must not show a hitch.
