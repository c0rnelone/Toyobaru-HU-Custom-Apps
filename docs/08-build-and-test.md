# 08 — Build and test (without a vehicle)

## Build

Use env-var-driven `build.sh` — no hardcoded paths (see `examples/hello/build.sh`
and `examples/vehicle-view/build.sh`):

```sh
AMXMLC=/path/to/amxmlc bash build.sh                     # hello (zero deps)
AMXMLC=... ANE=... FRAMEWORK_SWC=... bash build.sh       # full skeleton (vehicle-view)
```

Verify the output: header `ZWS` (`5d 00 00 20`) + SWF v21; size in the tens of KB
(the framework is not embedded).

## Zero-dependency template (`examples/hello`)

Plain `flash.display.Sprite` + `TextField` only — compiles with amxmlc alone.
Ideal for first contact with the toolchain and for layout experiments.

## Synthetic viewer (`examples/hello/src/SynthViewer.as`)

Animates simulated gear/speed/RPM at 10 Hz with the same data shapes the real
views consume — iterate on layout and gauges without a unit.

## Simulator fallback in real apps (`examples/vehicle-view`)

Presenter pattern `[V]`:

- Try the real service; if it is unavailable (null proxy or `initialize() != 0`),
  start a pure-AS3 car simulator at 10 Hz and show a visible **SIMULATED** badge
  — never fake data silently.
- A `FORCE_SIM` constant forces simulator mode in test builds (useful when the
  service exists but delivers nothing).
- The simulated drive cycle mimics real usage: OFF → IGN → START (idle ramp) →
  DRIVE (random target speed, realistic acceleration) → CRUISE → BRAKE → STOP
  (+ occasional rev sessions); RPM derived per gear, odometer accumulation, fuel
  burn, temperature warm-up. Sanity-checked against a Python mirror
  (`mockups/sim_sanity.py`).

## Preview rendering without hardware

The vehicle-view example ships a PIL renderer (`mockups/render_gt.py`) that
replays the same geometry as the AS3 (4× supersampling, DejaVu font, alpha
compositing) — generate preview PNGs for layout QA before compiling.

## On-device logging

The platform logging ANE (DltLog) writes to the unit's log system — that is the
way to debug on real hardware.

## Honesty about runtime status

`examples/vehicle-view` compiles but has **not** been runtime-tested at publish
time — treat on-device behavior as `[GAP]` until verified on a unit.
