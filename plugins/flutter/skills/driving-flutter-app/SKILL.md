---
name: driving-flutter-app
description: "Launch and drive the debug app (simulator, emulator, web) through Marionette: hot reload, flows, logs, screenshots, frame captures. Use for a live check, manual QA, or debugging."
---

# Driving the Flutter app

App launch configs, Marionette URIs, and the backend the debug app talks to are in `CLAUDE.md` → Project facts. For M/L tasks the live check is the `core:manual-qa` pass, which launches the app itself (Launch below); the lead does a short pass itself only for small changes.

## Launch (manual QA)

The lead uses the user's running app; `core:manual-qa` starts its own from its worktree, never a second instance on the same port.

- Backend first: the local stack from Project facts (emulators or containers with the demo seed), or staging when the brief allows it.
- Mobile: boot a device (`xcrun simctl boot "<name>"` and `open -a Simulator`; `emulator -avd <name> &`), then run the launch config's arguments by hand: `flutter run --flavor <non-prod> -t lib/main.dart -d <device id> --host-vmservice-port=<port> --disable-service-auth-codes <its --dart-define flags>` in the background with the log in the scratch folder; the URI is `ws://127.0.0.1:<port>/ws`.
- Web: `flutter run -d web-server --web-port <port> <defines>` for a debug run (Marionette as below), or `flutter build web <defines>` served by a static server; drive it with Playwright (`page.screenshot`, `context.newPage` for a second tab, `context.setOffline`, `page.route` to slow a request).
- Frame captures: iOS `xcrun simctl io booted recordVideo <file>.mp4`, Android `adb shell screenrecord`, web Playwright `recordVideo` or a screenshot every ~100 ms; split a recording with `ffmpeg -i <file> -vf fps=10 <dir>/%03d.png` and look at the frames around each action.

## Connect

1. The app must run from a launch config in Project facts (`dev-agent` pins the VM service port and disables auth codes so the MCP servers can attach; debug-only, on a trusted machine, never with a production backend), or from Launch above. If none is running and you are the lead, ask the user to start one. Never launch a second instance.
2. Marionette `connect` to the app's URI. A 403 means the DDS still uses an auth code: take the `ws://…/<code>/ws` URI from the app's debug console ("Debug service listening on"). Connect fails → there is no debug session; say so and skip the live pass.
3. Apply edits with `hot_reload`; use `hot_restart` after changes to `initState`, globals, DI, or `main()`. Skip for comment-only edits.

## Walk the flow

- Find targets with `get_interactive_elements` (the app's widget keys make this reliable), then `tap`, `enter_text`, `scroll_to`, `press_key`, `press_back_button`.
- Check the states the change touches: loading, empty, error, success, saving — and the neighboring screens that share its widgets or blocs.
- Screenshots (`take_screenshots`) cost context: take them only where they show something, and at the window or device sizes Project facts names.

## Diagnose

- `get_logs` for app logs.
- Runtime errors and the widget tree: the `dart` MCP server (`get_runtime_errors`, `widget_inspector`) once connected to the IDE's tooling daemon — ask the user for the DTD URI ("Dart: Copy DTD URI to Clipboard") and pass it to `dtd`.
- Layout errors (overflow, unbounded constraints): `flutter-fix-layout-issues`.

## Accessibility

- Labels: read them in the widget tree (tooltip or semantics label); decorative images are not announced.
- Large text: system text scale ~2.0 (Android `adb shell settings put system font_scale 2.0`; iOS Simulator `xcrun simctl ui booted content_size accessibility-large`; web: browser zoom 200%): no overflow stripes, clipped copy, or unreachable buttons. Restore the setting afterwards.
- Web keyboard: Tab through in visual order with visible focus; Enter / Space activates; Escape closes dialogs.
- Where order matters (forms, dialogs, custom layouts): the screen reader (TalkBack / VoiceOver) reading order follows the visual order.

## Data safety

The debug app talks to a non-production backend — staging or local emulators (Project facts; `di` rule → Build configuration). If it points at production, stop and tell the user. Create data only under the test account; delete, publish, pay, or send anything outward only when the user allowed it for this run.

## Gotchas

- Capturing frames only after the server answered misses the flicker: start the recording or burst before the tap and stop it after the screen settles.
- Checking saved data instead of the screen passes a broken screen: compare what every surface shows, then reload and compare again.
- Flutter web under Playwright: enable semantics first (click `flt-semantics-placeholder`), then use aria-label and role locators. `fill()` does not reach Flutter text fields: click, wait ~400 ms, and type with `page.keyboard`; filled fields lose their aria-label, so read values from the screen, not `inputValue()`.
- A plain static server (`python3 -m http.server`) has no SPA fallback: a reload or deep link answers 404. Serve `build/web` with a fallback to `index.html`.
