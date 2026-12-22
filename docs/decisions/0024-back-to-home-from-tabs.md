# 0024 — System back from any tab returns to Home instead of exiting

## Status

Accepted. Extends ADR 0023 (five-tab shell).

## Context

With the bottom navigation now holding five top-level tabs (Home, Qibla,
Worship, Calendar, Settings), each branch is a single route in
`StatefulShellRoute.indexedStack`. Pressing the Android back button or using
the back gesture on any tab other than Home popped the root route and closed
the app instead of returning to Home.

User request: *"when I am in any menu apart from home and I swipe back, it
should take me home not exit the app."*

## Decision

`MainShell` wraps its `Scaffold` in a `PopScope` (`main-shell-pop-scope`):

```dart
final isHome = navigationShell.currentIndex == 0;
return PopScope(
  key: const ValueKey('main-shell-pop-scope'),
  canPop: isHome,
  onPopInvokedWithResult: (didPop, result) {
    if (didPop) return;
    if (navigationShell.currentIndex != 0) navigationShell.goBranch(0);
  },
  child: Scaffold(...),
);
```

Resulting behaviour:

| Where the user is | System back / back gesture |
| --- | --- |
| Any tab other than Home (Qibla, Worship, Calendar, Settings) | Returns to **Home** (tab index 0) instead of exiting; the app stays open |
| Home | Not intercepted (`canPop: true`) — back exits the app normally |
| A pushed page above the tabs (`/times` Prayer Times, settings sub-pages, sheets) | Pops the pushed page to its parent first (normal route pop); the next back from a non-Home tab goes Home |

Notes:

- Works the same for the Android back button, the Android predictive back
  gesture, and browser/system back requests reaching `WidgetsBinding`.
- Works in Arabic (right-to-left); the selected tab is reset to the Home
  branch in both languages.
- Switching to Home uses `navigationShell.goBranch(0)`, so Home's scroll
  position is preserved by the shell's `IndexedStack`.
- Sheets/dialogs shown on top of the shell handle back themselves (they are
  routes above the shell), so a sheet closes before the tab logic runs.

## Consequences

- Back never closes the app from a non-Home tab; only Home (or closing a
  sheet/pushed page chain back to Home) leads to exit.
- Widget tests (`test/widget/back_navigation_test.dart`, 5 tests) drive the
  platform `popRoute` path for every tab, tab switching via the nav bar,
  pushed sub-pages (Settings → Language), the pushed Prayer Times page and the
  Arabic RTL shell; they also assert `PopScope.canPop` is `false` on non-Home
  tabs and `true` on Home.
- Suite count: **483** passing tests. README, ADR 0012 and the manual QA
  checklist were updated.
