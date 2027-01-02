#!/usr/bin/env bash
# Builds one thin macOS updater: UI helper (native/) embedded, `dart compile exe`,
# minimum macOS check. The macOS jobs of .github/workflows/build.yml run it too.
#
# Usage: scripts/macos/build_slice.sh [--beta | --stable]
#
# The architecture is the one of the Dart SDK that runs the build: `dart compile
# exe` cannot cross-compile to macOS. Build each slice on a Mac of its
# architecture, or on Apple Silicon build the x64 one with an x64 Dart SDK, which
# runs under Rosetta:
#   DART=~/dart-sdk-x64/bin/dart scripts/macos/build_slice.sh
#
# Output: dist/morpheus_updater_osx_<aarch64|x64>. The library embedded into
# lib/src/generated is restored afterwards, so nothing is left to commit.
source "$(dirname "$0")/common.sh"

for arg in "$@"; do
  case $arg in
    --beta) set_channel true ;;
    --stable) set_channel false ;;
    -h | --help) usage; exit 0 ;;
    *) die "unknown argument: $arg (see --help)" ;;
  esac
done

dart=${DART:-dart}
case $("$dart" --version 2>&1) in
  *macos_arm64*) arch=arm64 cmake_arch=arm64 asset=morpheus_updater_osx_aarch64 ;;
  *macos_x64*) arch=x64 cmake_arch=x86_64 asset=morpheus_updater_osx_x64 ;;
  *) die "$dart is not a macOS Dart SDK" ;;
esac

trap 'git checkout -- lib/src/generated' EXIT

step "Building the $arch updater ($CHANNEL) with $dart"
"$dart" pub get

step "UI helper"
# The helper must match the slice, not the host: under Rosetta clang would
# otherwise build an arm64 helper for the x64 updater.
"$dart" run tool/build_ui.dart --embed -- "-DCMAKE_OSX_ARCHITECTURES=$cmake_arch"

step "Updater"
mkdir -p dist
"$dart" compile exe "-DMORPHEUS_BETA=$BETA" bin/morpheus_updater.dart \
  --target-os=macos "--target-arch=$arch" -o "dist/$asset"

step "Minimum macOS version"
check_min_macos "dist/$asset" build/native/out/morpheus_ui
