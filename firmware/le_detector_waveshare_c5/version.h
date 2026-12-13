// SPDX-License-Identifier: GPL-3.0-only
#pragma once

// Firmware version shown on the boot screen.
//
// Release builds (tools/build_web.sh, run by the web-flasher workflow on a
// v* tag) write version_gen.h next to this file with the tag, e.g.
// #define FW_VERSION "v1.0.0", and delete it after the build. Any other
// build - Arduino IDE, plain arduino-cli - has no version_gen.h and shows
// "dev", so a self-built unit is never mistaken for a release.
#if __has_include("version_gen.h")
#include "version_gen.h"
#endif

#ifndef FW_VERSION
#define FW_VERSION "dev"
#endif
