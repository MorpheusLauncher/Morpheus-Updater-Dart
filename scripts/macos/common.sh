# Shared by the scripts in this folder: source it, do not run it.
# Moves to the project root and sets MACOS_MIN_VERSION, BETA and CHANNEL.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../.."

# Errors and warnings, as annotations in GitHub Actions.
die() {
  if [ "${GITHUB_ACTIONS:-}" = true ]; then echo "::error::$*"; else echo "error: $*" >&2; fi
  exit 1
}
warn() {
  if [ "${GITHUB_ACTIONS:-}" = true ]; then echo "::warning::$*"; else echo "warning: $*" >&2; fi
}
step() { printf '\n==> %s\n' "$*"; }

# Prints the comment block after the shebang: the script's help.
usage() { sed -n '2,/^[^#]/{/^#/s/^# \{0,1\}//p;}' "$0"; }

# Oldest macOS the updater supports, set by the Dart runtime (Dart 3.14 builds it
# with mac_sdk_min 14.0), not by us: the launcher GUI alone needs 13.5. Read from
# the UI helper's deployment target, so it is set in one place.
MACOS_MIN_VERSION=$(sed -n 's/^set(CMAKE_OSX_DEPLOYMENT_TARGET "\([0-9.]*\)".*/\1/p' native/CMakeLists.txt)
[ -n "$MACOS_MIN_VERSION" ] || die "CMAKE_OSX_DEPLOYMENT_TARGET not found in native/CMakeLists.txt"

# Release channel: $MORPHEUS_BETA (set by CI), overridden by --beta / --stable.
set_channel() {
  case $1 in
    true) BETA=true CHANNEL=Beta ;;
    false) BETA=false CHANNEL=Stable ;;
    *) die "invalid channel '$1': expected true (Beta) or false (Stable)" ;;
  esac
}
set_channel "${MORPHEUS_BETA:-false}"

# Fails if a Mach-O file needs a newer macOS than MACOS_MIN_VERSION: it would not
# start on supported systems.
check_min_macos() {
  local bin minos failed=0
  for bin in "$@"; do
    minos=$(vtool -show-build "$bin" | awk '$1 == "minos" || $1 == "version" { print $2; exit }')
    echo "$bin ($(lipo -archs "$bin")) requires macOS ${minos:-?}"
    if [ -z "$minos" ] || [ "$(printf '%s\n' "$minos" "$MACOS_MIN_VERSION" | sort -V | tail -1)" != "$MACOS_MIN_VERSION" ]; then
      warn "$bin requires macOS ${minos:-?} (> $MACOS_MIN_VERSION)"
      failed=1
    fi
  done
  [ $failed = 0 ] || die "binaries newer than macOS $MACOS_MIN_VERSION"
}
