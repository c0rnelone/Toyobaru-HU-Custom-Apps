#!/usr/bin/env bash
# Builds the installer view VIEW_MODE_APPDOOR.swf.
# No ServiceContainer ANE is needed: the installer never touches the vehicle bus,
# it talks to the appdoor daemon through files. Only the Director framework SWC is required.
#   FRAMEWORK_SWC=/path/to/director_fw.swc bash build.sh
#   AMXMLC=/path/bin/amxmlc FRAMEWORK_SWC=/path/to/director_fw.swc bash build.sh
set -euo pipefail
cd "$(dirname "$0")"

AMXMLC="${AMXMLC:-}"
if [ -z "$AMXMLC" ]; then
  for c in amxmlc /opt/adobe/air_sdk/bin/amxmlc; do
    if command -v "$c" >/dev/null 2>&1; then AMXMLC="$c"; break; fi
  done
fi
[ -n "$AMXMLC" ] || { echo "ERROR: amxmlc not found; export AMXMLC=/path/bin/amxmlc (AIR SDK 32 compiler)" >&2; exit 1; }
echo "amxmlc: $AMXMLC"

# Director framework (Feathers/Starling/robotlegs/BaseScreen/BaseApplication),
# extracted from the stock Director20FHI.swf with FFDec.
FRAMEWORK_SWC="${FRAMEWORK_SWC:-}"
if [ -z "$FRAMEWORK_SWC" ] || [ ! -f "$FRAMEWORK_SWC" ]; then
  echo "ERROR: set FRAMEWORK_SWC to the Director framework SWC (Feathers/Starling/robotlegs/" >&2
  echo "       BaseScreen/BaseApplication), extracted from the stock Director20FHI.swf with FFDec." >&2
  echo "       See docs/02-toolchain.md for how to obtain it." >&2
  exit 1
fi
echo "framework: $FRAMEWORK_SWC"

# NOTE: external-library-path MUST use +=. Without it, amxmlc overrides the
# air-config.xml default (airglobal.swc moves from external to library-path) and the
# 266 flash.*/avmplus classes get EMBEDDED in the SWF, which collides with the class
# identity of the Director runtime (silent non-render plus a deferred exit 101).
# Verified with `ffdec -export script` on a SWF built the wrong way.
# compress=false: FWS output (removes the ZWS variable while debugging; the head unit
# ships both FWS and ZWS factory views, but FWS loads without LZMA decompression).
# keep-as3-metadata: robotlegs injects through [Inject]; without this flag the metadata
# is stripped (TypeError #1009 in startLauncher). The factory Director keeps
# Inject/PostConstruct/PreDestroy.
"$AMXMLC" \
  -swf-version=21 \
  -source-path src \
  -compiler.external-library-path+="$FRAMEWORK_SWC" \
  -compiler.compress=false \
  -compiler.keep-as3-metadata+=Inject,PostConstruct,PreDestroy \
  -debug=false \
  -output VIEW_MODE_APPDOOR.swf \
  src/VIEW_MODE_APPDOOR.as

echo "OK -> VIEW_MODE_APPDOOR.swf"
