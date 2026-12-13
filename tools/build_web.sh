#!/usr/bin/env bash
# Build the firmware and assemble the browser flasher site.
#
#   tools/build_web.sh <site-dir> <version>
#
# <site-dir> gets index.html, manifest.json and firmware/*.bin, ready to
# serve (GitHub Pages in CI; `python3 -m http.server` locally - Web Serial
# works on localhost). Used by .github/workflows/web-flasher.yml.
set -euo pipefail

SITE=${1:?site dir}
VERSION=${2:?version}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
SKETCH="$ROOT/firmware/le_detector_waveshare_c5"
NAME=le_detector_waveshare_c5.ino
FQBN=esp32:esp32:esp32c5:FlashSize=16M,PSRAM=enabled,CDCOnBoot=cdc,PartitionScheme=app3M_fat9M_16MB
BUILD=$(mktemp -d)
VERSION_H="$SKETCH/version_gen.h"
trap 'rm -rf "$BUILD" "$VERSION_H"' EXIT

# Stamp the version onto the boot screen (see version.h). Removed again on
# exit so the working tree stays clean.
printf '#define FW_VERSION "%s"\n' "$VERSION" > "$VERSION_H"

arduino-cli compile --fqbn "$FQBN" --build-path "$BUILD" "$SKETCH"

# Offsets must match the core's upload command for the C5 (bootloader at
# 0x2000, not 0x0 as on the original ESP32). They're read from the build's
# own flash_args so a core update can't silently move them.
offset() { awk -v f="$1" '$2 == f { print $1 }' "$BUILD/flash_args"; }
BOOT=$(offset "$NAME.bootloader.bin")
PART=$(offset "$NAME.partitions.bin")
OTA=$(offset boot_app0.bin)
APP=$(offset "$NAME.bin")
for v in BOOT PART OTA APP; do [ -n "${!v}" ] || { echo "no offset for $v in flash_args" >&2; exit 1; }; done

rm -rf "$SITE"
mkdir -p "$SITE/firmware"
cp "$BUILD/$NAME.bootloader.bin" "$SITE/firmware/bootloader.bin"
cp "$BUILD/$NAME.partitions.bin" "$SITE/firmware/partitions.bin"
cp "$BUILD/boot_app0.bin"        "$SITE/firmware/boot_app0.bin"
cp "$BUILD/$NAME.bin"            "$SITE/firmware/app.bin"
sed "s/@VERSION@/$VERSION/g" "$ROOT/web/index.html" > "$SITE/index.html"

cat > "$SITE/manifest.json" <<JSON
{
  "name": "LE Detector (Waveshare ESP32-C5-Touch-LCD-3.5)",
  "version": "$VERSION",
  "new_install_prompt_erase": true,
  "builds": [
    {
      "chipFamily": "ESP32-C5",
      "parts": [
        { "path": "firmware/bootloader.bin", "offset": $((BOOT)) },
        { "path": "firmware/partitions.bin", "offset": $((PART)) },
        { "path": "firmware/boot_app0.bin",  "offset": $((OTA)) },
        { "path": "firmware/app.bin",        "offset": $((APP)) }
      ]
    }
  ]
}
JSON
echo "site ready in $SITE (version $VERSION)"
