# Toyobaru HU Custom Apps

Community guide for building custom HMI apps ("views") for the second-generation
Toyota GR86 / Subaru BRZ head unit (Denso CP1 family, Adobe AIR runtime).

**Scope: app creation only.** This repository contains development knowledge —
platform architecture, toolchain, project skeleton, stock patterns, strings/design,
and the package format — and nothing else. It is written so that any developer — or
any LLM assistant, including ones with strict content policies — can help build apps
for this platform without hitting unrelated refusals.

## Quick start (zero-dependency template)

```sh
cd examples/hello
AMXMLC=/path/to/airsdk/bin/amxmlc bash build.sh   # -> hello.swf + synthviewer.swf (SWF v21)
```

The synthetic viewer animates simulated gear/speed/RPM at 10 Hz — iterate on layout
without a vehicle.

## Contents

| Doc | What it covers |
|---|---|
| `docs/01-platform-architecture.md` | what an "app" is on this head unit |
| `docs/02-toolchain.md` | AIR SDK 32 + amxmlc flags, platform libraries, output format |
| `docs/03-project-skeleton.md` | the stock 9-class skeleton and naming conventions |
| `docs/04-views-and-presenters.md` | lifecycles, graphics (Quad-only), text constraints |
| `docs/05-services-and-data.md` | ServiceContainer patterns, service catalog, persistence |
| `docs/06-strings-and-design.md` | allWords/XLIFF tiers, ATF design, market variants |
| `docs/07-packaging.md` | the package format the unit's installer consumes |
| `docs/08-build-and-test.md` | building, simulators, previewing without hardware |
| `docs/09-faq-pitfalls.md` | 15 pitfalls that cost real development time |
| `docs/10-home-menu-tiles-and-launch.md` | home tiles, factory icons, labels, launch |

## Examples

- `examples/hello/` — minimal template, plain `flash.*` only, no ANE or framework needed.
- `examples/vehicle-view/` — a complete app: vehicle-data view ("GR Motorsport
  Telemetry" layout) plus a built-in car-parameter simulator; compiles to ZWS v21.
  Status: compiles, not runtime-tested (see its README).

## Verification policy

Statements marked `[V]` were verified against firmware artifacts and the toolchain
(compilation, formats, bytecode). Runtime behavior on a unit is verified per example
and stated explicitly. `[GAP]` marks plausible-but-unverified claims.

## Contributing

Issues and PRs welcome — app-creation content only, neutral development language,
English. Keep probes and claims reproducible (compiler version, exact flags).

## License

MIT — see `LICENSE`.

## Support

I build and share projects for free. If something I made was useful to you, or you
just want to support what I do, consider buying me a coffee. No pressure, every cup
is appreciated.

[![Buy Me a Coffee](https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png)](https://buymeacoffee.com/c0rnel)
