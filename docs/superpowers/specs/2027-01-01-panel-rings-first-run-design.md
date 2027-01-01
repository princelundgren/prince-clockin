---
status: building
governs:
  - PrinceClockInCore/Sources/PrinceClockInCore/Tiles.swift
  - PrinceClockInCore/Sources/PrinceClockInCore/RingSightings.swift
  - PrinceClockIn/PrinceClockIn/TileView.swift
  - PrinceClockIn/PrinceClockIn/TimerRing.swift
  - PrinceClockIn/PrinceClockIn/PanelView.swift
  - PrinceClockIn/PrinceClockIn/AppDelegate.swift
---

# PrinceClockIn: timer rings and first run

Changes two parts of the [main design](2026-11-17-princeclockin-design.md): how a login tile shows
its timer, and what the panel shows before any login is tracked.

## Why

The app should be one people remember, not only one that works (Prince, 2027-01-01). Today the
tiles are tinted boxes that show time only as text, and setting up means adding logins one at a
time from Settings' + menu, where a Databricks, gcloud or Azure login gets no session length and so
doesn't notify until one is set.

## Goals

- Each timed login shows how much of its session is left, at a glance.
- Every found login is tracked, with its session length, in one step in the panel.

## Non-goals

- The menu bar icon stays as it is: no progress or countdown.
- Tile order, grouping, presets and the panel's width stay.

## Anti-goals

- A ring that shows a fraction the app doesn't know.
- Anything tracked before the user clicks the button.

## Approaches

| Panel | Trade-off | Verdict |
|---|---|---|
| A ring around each tile's symbol, draining with the session | Smallest change. A nearly expired ring is a sliver, so colour and text still warn | **Chosen** (Prince, 2027-01-01) |
| A large countdown above a compact list | Fastest answer. Repeats the list and takes height | Rejected |
| A bar per tile on one 8-hour scale | Compares logins. Longer sessions are cut off | Rejected |

| First run | Trade-off | Verdict |
|---|---|---|
| Found logins by cloud, each with its session length | A length can be set before the first login. Denser, and asks what the user may not know | **Chosen** (Prince, 2027-01-01) |
| Found logins in one ticked list | Quickest. Logins with no length don't notify until one is set | Rejected |

## Timer rings

The tile's leading symbol becomes a ring with the state's mark inside it.

| State | Ring | Mark |
|---|---|---|
| OK or expiring | arc of time left ÷ session length, clockwise from 12, in the state's colour | `checkmark`, `clock` |
| Expired, logged out | empty track | `xmark` |
| Still valid | empty track | `clock.badge.checkmark` |
| No timer, or logged in with no expiry | dashed track | `timer`, `checkmark` |
| Running, queued, failed, not yet approved, "Was that you?" | none: as today | as today |

- The fraction is held within 0 to 1, and is part of the core's `TilePresentation`.
- The arc meets 3:1 against its tile's tint in light, dark and Increase Contrast.
- The ring is hidden from VoiceOver: the tile's label already says the state and time.

**Refill.** The panel closes when the login's browser or Terminal takes focus, so a refill on
success would go unseen. The panel keeps in memory only the login time it last showed for each
login, "none" included. When the panel opens, a ring with an arc whose login time is newer than
that, or was last shown with none, sweeps from empty to its value in under a second. A login that
finishes while the panel is open sweeps at once and counts as shown. Nothing sweeps the first time
a login is shown after launch, or with Reduce Motion on.

**Still valid** keeps its first line. The text below shortens to "The session length may be too
short." with an Edit Session Length… link in place of the button.

## First run

With no login tracked and at least one found, the panel shows the setup list in place of the
empty state. With none found, or while discovery reads, the empty state stays as it is.

- A title, "Set Up Your Logins", and "Choose how long each sign-in lasts."
- A section per cloud with a found login: AWS, Databricks (account profiles included), Google
  Cloud, Azure, each in the + menu's order.
- A row per login: a checkbox, ticked; its name; a Session Length pop-up, the same list as
  Settings, at 8 hours for AWS and No timer for the rest. Custom… shows an hours field under the
  row, which refuses what New custom login refuses, an empty field included; Return in it commits
  the hours and tracks nothing.
- Under the list: "With No timer, a login has no countdown and no notification."
- Launch at login, showing the system's current state and applying at once, with General's
  approval and error text.
- **Track N Logins** ("Track 1 Login" for one, "Track Logins" for none), the panel's one
  prominent button and Return's target outside an hours field, disabled with none ticked or a
  ticked row's hours refused. It tracks the ticked logins with their lengths, in the list's order.
- **Add a custom login…**, which opens Settings → Logins on New custom login.

A long list scrolls, with the button staying in view. Ticks and lengths are dropped when the panel
closes, as a Set Timer draft is. A new login's countdown starts at the first login the app sees, so
until then its ring is dashed.

Settings' + menu is unchanged: adding there still asks nothing more. That decision (2026-11-21) was
about a Set Timer prompt after each add; here the length is chosen once, beside the name, before
anything is tracked.

## Core and tests

`PrinceClockInCore` decides the ring's fraction and style, which logins sweep, and the setup
list's sections, defaults, button title and the logins it produces; each is tested with
`swift test`. The drawing, the animation and the controls are checked by hand on a Mac, in light,
dark, Increase Contrast, Reduce Motion, VoiceOver and Keyboard Navigation.

## When built

The same change folds this into the main design (Panel, Tiles, empty states), updates the README's
text and panel images, and retires this file.
