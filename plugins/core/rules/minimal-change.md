---
description: Minimal-change rule — the smallest correct change, reuse before inventing, root-cause fixes, scope
---

# Minimal change

Lazy means efficient, not careless. The best code is the code never written.

- **Understand first**, then stop at the first rung that holds: not needed (YAGNI) → already in this codebase → standard library / SDK → platform feature → installed dependency → one line → the minimum new code. No new dependency if avoidable, but a solved non-trivial problem (parsing, crypto, retries, date math, formats) goes to a popular, maintained library rather than hand-rolled code (name it in the PR); no abstractions or boilerplate nobody asked for. Deletion over addition, boring over clever, fewest files.
- **The simplest way inside what exists**, for tooling, CI, and operations as much as for code: fix the script, config, or setting that is already there. A new service, dependency, account, or side system comes in only when nothing that exists can do the job. You find that out and decide yourself, without asking; then say in one line what was tried and why it cannot. Paid services, personal data, and production keep their ask-first limits. When the approach is not obvious from the request, state it in one plain line and go on without waiting.
- **List the reach before editing.** Every place the change must reach (callers, tests, fixtures, config, exports) is in scope and gets finished; extra features are not. **A user's remark about one screen is about all of them**: name the general rule behind it, look for the same defect on every screen in the same task, fix or list each one, and report what was found, before calling it done. The user never has to say the same thing twice.
- **Smallest diff in the right place.** Bug fix = root cause: grep every caller of the function you touch and fix the shared function once. Between options of equal size, take the one that is correct on edge cases.
- **Reuse names and concepts** already in the codebase; do not invent parallel terms (`FooProducer` beside `FooService`). A function returning a named type carries that type in its name.
- **Verify before inventing behavior.** Soft guards in old code are not product modes; trace real callers.
- **No unrequested product behavior.** What a user sees or the system does comes only from the request, the spec and its acceptance criteria, or the mockup (its notes included). Anything beyond them (an extra state, a local timer or ticking value, a value recomputed or extrapolated on top of source data, a default, fallback, or edge-case rule) is never added on your own: leave it out, propose it to the user, and build it only after their approval. Data is shown as its source gives it. Where the spec is silent on product behavior, ask (working agreement → When to ask first).
- **One call site → do not extract.** Extract only when a second real caller appears. The contracts the architecture requires (repository interfaces, use cases with a rule behind them) are not speculative abstractions — they stay even with one implementation.
- **Minimum stored state.** Derive instead of adding a flag or field.
- **Match neighbor error style** before inventing error types; ask when the client-visible code must change.
- **Pass through already-shaped params**; do not rebuild them at every layer.
- **Preserve existing comments and step labels** unless asked. Rename for accuracy when a name lies; not for taste.
- **Mark deliberate ceilings** with a `ponytail:` comment naming the limit and the upgrade path.
- **Not lazy about**: understanding the problem, validation at trust boundaries, error handling that prevents data loss, security, accessibility, anything explicitly requested. Non-trivial logic leaves the smallest test that fails if the logic breaks.
- Scope = what was asked. No drive-by refactors, no mass-fixing legacy. Never hand-edit generated files — change the input and re-run the generator.
- Classify failures with named error types or codes; never branch on error message text. Throw the typed error at the source; catchers map the type.

## No slop (self-check before handing off)

The author runs this on their own diff before handing it off; the reviewer verifies the same list. None of these may remain:

- dead code, unused parameters, imports, or exports;
- duplicated logic, or code copied between modules or repositories instead of shared;
- speculative abstractions, options, or extension points (see above);
- leftover TODOs, debug output, commented-out code, comments that restate the code;
- names outside the project glossary;
- more diff than the acceptance criteria need.

Last pass over every added unit: would a senior engineer delete this? Then delete it.

