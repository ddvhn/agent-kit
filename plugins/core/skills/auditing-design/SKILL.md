---
name: auditing-design
description: "Audit an existing screen, flow, or feature: ranked findings, a fix spec, a clickable mockup. Use for a design audit or a UX review."
---

# Auditing a design

Run by `core:ux-designer` (or the lead when asked for a quick verdict). The result is something a developer can build from without asking: findings ranked by severity, a fix spec per finding, and a clickable HTML mockup of the fixed design. Project values: `CLAUDE.md` → Project facts (UI skill, platforms, narrowest window, how the app runs for manual QA).

## 1. Scope

- Name what is audited (a screen, a flow, a whole feature), for which user, on which platforms and window sizes, and the jobs the user comes for. Write the journeys you will walk: from scratch, in the user's order, with the real-life detours (reload, Back, a failed request, an empty state, long content).
- Read the spec and the feature docs: an audit judges against what the product promised, not against taste.

## 2. Evidence from the running app

- Judge the screen, not the code: screenshots of every step and state from a running build against a non-production backend, frame bursts around actions (a frame every ~100 ms) to catch flicker, jumps, and stale values. Take them yourself through the stack skill (Flutter: `driving-flutter-app`) or ask the lead for a `core:manual-qa` pass with your journeys.
- Read the code only to name where a finding lives (screen, widget, key) and to tell a bug from a design choice.
- Every finding cites its evidence: the screenshot or frame, the step, what the screen shows.

## 3. Evaluate

**Every screen and state gets a written verdict**, not only the ones with findings: a table in the audit file with the screenshot, screen, state, what a first-time user does next and where on the screen they look for it, OK or the finding id. A screenshot without a row was not audited.

Go through each lens and note what fails:

1. **Task success**: can a first-time user finish each job without help? Where do they hesitate or go wrong? On every screen, what does it demand that the app could do without (a required field, a confirmation, a tap that would break nothing if skipped)? That is P1. Count the steps to the first result, walk it as somebody else, and look for who ends up wrong but sure: `shaping-ux-flows`.
2. **Truth on screen**: every surface showing the same fact agrees, after every action and after a reload; status names the real step; nothing flickers, jumps, or shows a stale value first.
3. **Action hierarchy and data-loss protection**: one primary action per screen, visually first; every destructive or bulk action (delete, revert all, replace, leave with unsaved edits) is guarded (irreversible → a confirm naming what is lost; reversible → a timed Undo snackbar, about 10 s, instead of a dialog); one accidental click never drops work (P0 if it does); every destructive action is red wherever it appears, listed for all screens (`laying-out-screens`, rule 9); disabled actions say why; no dead ends.
4. **States**: empty (the next step shown where the user acts, on the empty map, list, or canvas itself, not only in a side panel or behind a "?"; missing is P1), field errors (aligned with the label and unit, not red before the user did anything wrong), loading (a skeleton in the shape of the content, static chrome drawn at once; bones only for real content shapes, with no extra fills or accents and in one theme color; a wholly unknown component, such as a card, a tile, or a chart, is one bone, not a bone per part; neighboring parts that load together are grouped; checked in every shipped engine, WebKit included), partial, error, offline, saving, success; a failure never wipes the screen. Each list, name, and sum also with the worst real data: [worst-case.md](worst-case.md).
5. **Clarity check**: on every screen and in every state, a first-time user can answer four questions without help:
  - **What is happening?** Every status names the real action in progress or done (Saving, Translating, Publishing, Saved 2 min ago). There is no generic "Processing", no made-up estimate, and no silent wait.
  - **What went wrong?** Every error says what happened, in the user's words, without raw codes or exception text. It also says what was kept: unsaved edits, the last good data.
  - **What do I do now?** Every error, empty, disabled, partial, and finished state shows the next step as a visible call to action. Retry, fix the field, add the first item, wait with progress, or go to the result. A disabled action says why, and what unlocks it.
  - **Did it work, and who sees it?** After an action the screen confirms the result and its reach, for example "Saved, travelers see it after Publish".

  Severity: a status or error that misleads about what happened, what is saved, published, or paid, or who sees it, is **P0**. A state that leaves the user asking "what now?" (no next step, a dead end, a raw error, a disabled action without a reason) is **P1**. Weak but correct wording is P2.
6. **Copy**: plain, specific, says the consequence and who sees a change, one name per concept.
7. **Consistency with the design system**: the product's tokens, components, and patterns (one status = one color and style everywhere, one spinner, dialog, and badge style); a one-off pattern without a reason is P1; platform conventions (Apple HIG, Material 3, web).
8. **Feel and polish**: content fades in instead of popping, no layout shift, transitions short and purposeful, reduced motion respected. A phone screen, and a web page on a phone: touch, motion, gestures, and keyboard by `polishing-mobile-feel`. A web page with a mouse and keyboard: `polishing-web-interfaces`.
9. **Layout**: measured, never by eye (`laying-out-screens` → Measure it): the distinct left edges, gaps, row heights, and target sizes of **all** audited screens together in one table, then per screen. First question: is there a system at all? Many edges and gap values are one P1 about the missing system, with the shared widgets to fix, not twenty small findings.
10. **Accessibility**: WCAG 2.2 AA and the stack's thresholds: contrast, targets, labels, focus and reading order, 2× text.
11. **Heuristics pass**: Nielsen's ten heuristics and the Laws of UX as a final sweep.

Benchmark against 2–3 strong products doing the same job (links): the bar is the market today.

## 4. Rank

| Severity | Means | Fix |
| --- | --- | --- |
| **P0** | Blocks a job, loses or corrupts data, misleads about what is saved, published, paid, or visible to others, an accessibility blocker, or a production call from a test setup | Now; blocks the merge or the release |
| **P1** | The screen misleads or confuses: a wrong or stale status, flicker or a jump that hides state, a broken action hierarchy, a missing state, copy that says the wrong thing; a layout without a system, a text that seems to belong to its neighbor, a control under the minimum target (`laying-out-screens` → Severity) | In the current feature or the next task |
| **P2** | Polish: a single stray gap or edge, wording that is correct but weak, motion | The «Later» list, batched |

- Doubtful findings (is it a bug or intended?) get a check against the spec and the docs; still unclear → a `core:reviewer` second opinion before it ranks as P0 or P1.
- **Ideas** that are not defects get their own block after the findings: at most 5, best first, one line each on what the user gains. Small touches pass the test of `shaping-ux-flows` → 5 first. The lead passes them to the user.
- A fix that changes product behavior (a new state, rule, default, or flow) is marked "needs the user's OK" (`minimal-change` → No unrequested product behavior); everything else is a fix of the existing design.

## 5. Fix spec and clickable mockup

For each P0 and P1, in the audit file:

- **Problem**: what the user sees, with the evidence.
- **Why**: the principle or guideline it breaks, and the user cost.
- **Fix**: the target design in words: layout, states, copy (keys and texts), motion (what moves, duration, easing).
- **Acceptance criteria**: observable, each one a test the developer writes first (a screen-consistency or widget test).
- **Where**: the screen, widget, or file it most likely lives in, and the size (S or M).

The mockup is one self-contained HTML file in the output folder: the fixed screens in the product's tokens, real copy, real sizes (phone width, the narrowest web window), **clickable**: links and buttons move between screens and states, a state switcher shows every state, CSS transitions show the motion. Mark each fixed spot with its finding id; a before/after toggle where it helps.

## 6. Hand-off

- The audit file (scope, the verdict table, findings ranked P0 → P2, ideas, fix specs, benchmark links) and the mockup path go to the lead.
- The lead turns P0 and P1 into tasks for `core:developer` (all findings of one screen or area in one task, the fix specs as the brief, tests first) and puts P2 on the «Later» list; "needs the user's OK" items go to the user first.
- After the fixes, re-audit only the fixed findings and their neighbors on the new build (`core:ux-designer` review mode).

## Gotchas

- An audit from code or saved data misses what the user sees: no finding without a screenshot or frame from a running build.
- «Off center», «too small», «answers late» are guesses until measured: reviewers looking at pictures report straight things as crooked and pass over the crooked ones. No number, no finding.
- A long list of P2 polish buries the one P0: rank first, and keep P2 to a short batched list.
- "Make it like product X" is not a fix: say which pattern to take and why it fits these users.
