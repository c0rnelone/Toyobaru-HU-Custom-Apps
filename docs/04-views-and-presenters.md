# 04 — Views and presenters: lifecycles, graphics, text

## Screen lifecycle (`BaseScreen`)

`create() → show() → hide() → destroy()`, plus `stateUpdate()` (called when the
app regains focus / state is refreshed). `[V]`

- `create()`: instantiate controls (Feathers `Button`/`Label`, framework
  `GeneralImage`), set text from allWords, apply `_design.setProperty(...)` and
  `addDisplayList()`. No service calls here — that is the presenter's job.
- `show()` / `hide()`: visibility and animations. The stock entry transition has
  no animation class (Global → Start).
- `stateUpdate()`: re-sync UI state (e.g., after returning from a popup).
- `destroy()`: release everything the view allocated.

## Presenter lifecycle (`StarlingMediator`)

`initialize()`: `[Inject]` the view screen → subscribe to services → start.
`destroy()`: **strict reverse-order teardown** — removeEventListener →
unsubscribe → stop → finalize → destroyInstance → remove buttons. `[V]`

Never leave a service listener alive after `destroy()` — a live listener keeps
the unloaded app alive (FAQ 7).

## PUBLIC field rule

Any view field the presenter touches must be PUBLIC (or expose a setter).
Private fields produce "Attempted access of inaccessible property" at runtime. `[V]`

## Text constraints (stock StarlingTextField fork)

Available: `text`, `fontSize`, `color`, `x`, `y` and the basic TextField API.
**Not available: `textWidth`, `textAlign`.** `[V]`

- Centering: estimate the width (`t.length × fontSize × 0.6`) and offset `x` by
  −estimate/2.
- One line per TextField; avoid `"\n"` (line breaks render unpredictably in the
  fork).
- Font: **Verdana** (the platform font).

## Graphics: Quad-only

`starling.display.Shape` and `starling.graphics.Graphics` do not resolve
(probe-verified) — vector drawing is not available. `[V]` Stock views draw with
ATF assets; for programmatic drawing, compose everything from
`starling.display.Quad`:

- Panels = border Quad + inset fill Quad.
- Arc/LED gauges = rotated Quads with `pivotX`/`pivotY`.
- Badges = nested Quads.
- Gauge convention: 0° = up, clockwise positive, 240° sweep; a point on the dial
  is `(cx + sin(θ)·r, cy − cos(θ)·r)`.
- Rotation is in radians; set the pivot so rotation stays anchored.

## Distraction guard

Respect `lockoutManager.functionEnabled(...)` when the view loses focus — the
platform gates interactions while driving. Stock apps check it before enabling
controls. `[V]`

## Deep-link (intents)

The platform launcher can open a view with parameters: on entry, the launcher
transition carries `activeContentsMonitor.optionInfo` — read optional parameters
there instead of hardcoding initial state. This is the same mechanism factory
deep-links use. `[V]`
