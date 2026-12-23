# appdoor: app installer view

`VIEW_MODE_APPDOOR` is an "APP INSTALLER" view that installs AIR apps onto the head
unit from a USB stick, with a SHA-256 consent step. It has two parts:

| Part | Path | Role |
|---|---|---|
| AIR view | `src/`, `VIEW_MODE_APPDOOR-app.xml` | UI: lists apps, asks for consent, shows progress |
| Daemon | `daemon/` | Backend: small static C Linux service that owns the `/data/apps` store |
| Strings | `allwords/` | Localization in 30 languages (XLIFF) |

Opening an installed app from the installer is **not implemented yet**: the view only
shows a "pending" notice.

## Build the view

Needs the AIR SDK compiler and the Director framework SWC
([toolchain](../../docs/02-toolchain.md)).

```bash
FRAMEWORK_SWC=/path/to/director_fw.swc bash build.sh      # -> VIEW_MODE_APPDOOR.swf
AMXMLC=/path/bin/amxmlc FRAMEWORK_SWC=/path/to/director_fw.swc bash build.sh
```

See [packaging](../../docs/07-packaging.md) and
[home-menu tiles and launch](../../docs/10-home-menu-tiles-and-launch.md) to get the
view onto the unit.

## Install protocol

A stick package is a folder `APPDOOR/apps/<pkg>/` holding the app files and an
`install.json` (`id`, `version`, `entry`, and `files[]` with `path` and `sha256`).
The stick must be mounted as `usb-*` under the stick root (`/media` by default).

1. **Ingest**: the daemon validates the id and relative paths, applies size quotas,
   and copies the files into `inbox/`.
2. **Verify**: each file's SHA-256 must match `install.json`.
3. **Stage**: the package moves to `staging/<pkg>/` with its metadata, including the
   SHA-256 of `install.json`.
4. **Consent**: the view shows the package and, on confirm, writes that hash to
   `requests/<pkg>.approve`. A hash mismatch discards the approval.
5. **Commit**: the daemon renames the release into `active/<id>/<version>-<sha8>/`,
   rewrites `manifest.json` atomically, and removes older releases of the same id.

The view and the daemon communicate only through these files; the view polls about
every 2 s.

The SHA-256 checks detect corruption and bind the consent to one `install.json`. They
do not prove who made the package. Signature checking (`install.json.sig`, ECDSA P-256)
is optional: unsigned packages are accepted unless the daemon runs with `--require-sig`,
and a signature is only verified when `/usr/bin/openssl` is present.

## Daemon

```bash
cd daemon
make          # static binary: appdoor
make test     # host test suite
```

Host run against a scratch store and a fake stick:

```bash
./appdoor --store /tmp/ad/store --stick-root /tmp/ad/media --once --dev-consent
# packages go in /tmp/ad/media/usb-test/APPDOOR/apps/<pkg>/
```

`--dev-consent` approves everything staged. Use it for testing only. Flags and store
layout are listed in [daemon/README.md](daemon/README.md).

## Localization

`allwords/` holds one `20FHI_Allwords_Appdoor_<Language>.xml` file per language. The
stock AllWords system picks the file matching the car's configured language
([strings and design](../../docs/06-strings-and-design.md)). `check_allwords.py` checks
the set.
