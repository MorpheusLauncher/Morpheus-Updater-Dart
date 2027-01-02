#!/usr/bin/env bash
# Builds Morpheus-<Channel>.dmg from the two thin updaters: app bundle, universal
# launcher, Icon Composer icon, signature, DMG, notarization. The macos-app job of
# .github/workflows/build.yml runs it too.
#
# Usage: scripts/macos/package_app.sh [--beta | --stable] [--adhoc] [--no-notarize]
#
#   --beta          Beta channel (default: Stable, or $MORPHEUS_BETA)
#   --adhoc         ad-hoc signature, no notarization
#   --no-notarize   sign with Developer ID but do not notarize
#
# Needs dist/morpheus_updater_osx_aarch64 and dist/morpheus_updater_osx_x64, built
# by build_slice.sh, and Xcode 26. Output: build/macos/Morpheus-<Channel>.dmg.
#
# Signing identity, the first one set of:
#   $MACOS_CERTIFICATE_P12        base64 .p12 (CI), imported into a temporary
#                                 keychain with $MACOS_CERTIFICATE_PASSWORD and
#                                 used as $MACOS_SIGNING_IDENTITY
#   $MACOS_SIGNING_IDENTITY       an identity of the user's keychains
#   the first "Developer ID Application" identity of the user's keychains
#   none: ad-hoc signature, no notarization
#
# Notarization credentials, the first one set of:
#   $APPSTORE_API_KEY_P8          base64 App Store Connect API key (CI), with
#                                 $APPSTORE_API_KEY_ID and $APPSTORE_API_ISSUER_ID
#   $NOTARY_PROFILE               notarytool keychain profile, default
#                                 morpheus-notary, stored once with:
#     xcrun notarytool store-credentials morpheus-notary --key AuthKey_<id>.p8 --key-id <id> --issuer <issuer>
source "$(dirname "$0")/common.sh"

adhoc=false
notarize=true
for arg in "$@"; do
  case $arg in
    --beta) set_channel true ;;
    --stable) set_channel false ;;
    --adhoc) adhoc=true notarize=false ;;
    --no-notarize) notarize=false ;;
    -h | --help) usage; exit 0 ;;
    *) die "unknown argument: $arg (see --help)" ;;
  esac
done

work=build/macos
app="$work/dmg/Morpheus $CHANNEL.app"
macos="$app/Contents/MacOS"
resources="$app/Contents/Resources"
dmg="$work/Morpheus-$CHANNEL.dmg"
# CI: the tag (v1.2.3 -> 1.2.3) or branch name. Locally: the pubspec version.
version=${GITHUB_REF_NAME:-$(awk '$1 == "version:" { print $2; exit }' pubspec.yaml)}
version=${version#v}

tmp=$(mktemp -d)
keychain=
cleanup() {
  [ -z "$keychain" ] || security delete-keychain "$keychain" || true
  rm -rf "$tmp"
}
trap cleanup EXIT

# --- Checks, before anything slow -------------------------------------------

check_inputs() {
  local slice
  for slice in dist/morpheus_updater_osx_aarch64 dist/morpheus_updater_osx_x64; do
    [ -f "$slice" ] || die "$slice missing: build it with scripts/macos/build_slice.sh"
  done
}

# assets/morpheus.icon is an Icon Composer file: only Xcode 26's actool compiles
# it. CI runners carry several Xcodes as /Applications/Xcode_<version>.app.
select_xcode() {
  local xcode
  if [ -z "${DEVELOPER_DIR:-}" ]; then
    xcode=$(ls -d /Applications/Xcode_26*.app 2>/dev/null | sort -V | tail -1 || true)
    [ -z "$xcode" ] || export DEVELOPER_DIR="$xcode/Contents/Developer"
  fi
  xcode_version=$(xcodebuild -version | awk 'NR == 1 { print $2 }')
  [ "${xcode_version%%.*}" -ge 26 ] || die "Xcode $xcode_version: the icon needs Xcode 26 (set DEVELOPER_DIR)"
}

# Sets identity (empty: ad-hoc) and keychain_args.
select_identity() {
  identity=
  keychain_args=()
  if [ "$adhoc" = true ]; then
    return
  elif [ -n "${MACOS_CERTIFICATE_P12:-}" ]; then
    keychain="$tmp/signing.keychain-db"
    security create-keychain -p ci "$keychain"
    security set-keychain-settings -lut 3600 "$keychain"
    security unlock-keychain -p ci "$keychain"
    # shellcheck disable=SC2046 # one keychain path per word
    security list-keychains -d user -s "$keychain" $(security list-keychains -d user | tr -d '"')
    echo "$MACOS_CERTIFICATE_P12" | base64 --decode > "$tmp/cert.p12"
    security import "$tmp/cert.p12" -k "$keychain" -P "${MACOS_CERTIFICATE_PASSWORD:-}" -T /usr/bin/codesign
    security set-key-partition-list -S apple-tool:,apple: -s -k ci "$keychain" >/dev/null
    rm "$tmp/cert.p12"
    keychain_args=(--keychain "$keychain")
    identity=${MACOS_SIGNING_IDENTITY:?MACOS_SIGNING_IDENTITY must be set with MACOS_CERTIFICATE_P12}
  else
    identity=${MACOS_SIGNING_IDENTITY:-$(security find-identity -v -p codesigning |
      sed -n 's/.*"\(Developer ID Application: .*\)"$/\1/p' | head -1)}
  fi
  if [ -z "$identity" ]; then
    # Apple Silicon refuses to run unsigned code. Users then need "Open Anyway".
    warn "no Developer ID identity: the DMG is ad-hoc signed and not notarized"
    notarize=false
  fi
}

# Sets notary_auth. Checked with Apple now rather than after the build.
select_notary_credentials() {
  if [ -n "${APPSTORE_API_KEY_P8:-}" ]; then
    echo "$APPSTORE_API_KEY_P8" | base64 --decode > "$tmp/AuthKey.p8"
    notary_auth=(--key "$tmp/AuthKey.p8" --key-id "${APPSTORE_API_KEY_ID:?}" --issuer "${APPSTORE_API_ISSUER_ID:?}")
  else
    notary_auth=(--keychain-profile "${NOTARY_PROFILE:-morpheus-notary}")
  fi
  xcrun notarytool history "${notary_auth[@]}" >/dev/null ||
    die "notarization credentials rejected: see --help, or pass --no-notarize"
}

# --- Bundle -----------------------------------------------------------------

# Dart executables cannot be merged with lipo (the runtime finds its snapshot by
# file offset, which moves in a fat file): the bundle holds both thin updaters
# and a small universal launcher, morpheus_updater, that runs the right one.
# Updaters up to 0.1.10 install the whole bundle and run morpheus_updater, so
# that name stays. The names must match lib/src/core/packages.dart.
build_executables() {
  mkdir -p "$macos"
  cp dist/morpheus_updater_osx_x64 "$macos/morpheus_updater-x64"
  cp dist/morpheus_updater_osx_aarch64 "$macos/morpheus_updater-arm64"
  clang -O2 -Wall -Wextra -Werror -arch x86_64 -arch arm64 "-mmacosx-version-min=$MACOS_MIN_VERSION" \
    native/macos_launcher/main.c -o "$macos/morpheus_updater"
  chmod +x "$macos"/morpheus_updater*
  lipo -info "$macos"/morpheus_updater*
}

# Assets.car (Liquid Glass icon, macOS 26+) plus morpheus.icns for older systems.
compile_icon() {
  mkdir -p "$resources"
  # The grep drops dyld's harmless "symbol ... missing from root" noise, printed
  # on systems with patched CoreMedia frameworks (Hackintosh).
  xcrun actool assets/morpheus.icon --compile "$resources" --app-icon morpheus \
    --output-partial-info-plist "$tmp/icon.plist" --platform macosx --target-device mac \
    --minimum-deployment-target "$MACOS_MIN_VERSION" 2>&1 >/dev/null | { grep -v '^dyld\[' || true; } >&2
  ls "$resources/Assets.car" "$resources/morpheus.icns"
}

write_info_plist() {
  cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key><string>morpheus_updater</string>
  <key>CFBundleIdentifier</key><string>it.morpheuslauncher.updater</string>
  <key>CFBundleName</key><string>Morpheus $CHANNEL</string>
  <key>CFBundleDisplayName</key><string>Morpheus $CHANNEL</string>
  <key>CFBundleIconFile</key><string>morpheus</string>
  <key>CFBundleIconName</key><string>morpheus</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>LSMinimumSystemVersion</key><string>$MACOS_MIN_VERSION</string>
</dict>
</plist>
PLIST
  plutil -lint "$app/Contents/Info.plist"
}

# --- Signature, DMG, notarization ---------------------------------------------

sign() {
  if [ -n "$identity" ]; then
    # Hardened runtime and a secure timestamp: both required by notarization.
    codesign --force --options runtime --timestamp ${keychain_args[@]+"${keychain_args[@]}"} --sign "$identity" "$@"
  else
    codesign --force --sign - "$@"
  fi
}

# Signed inside out: the thin updaters on their own (self-update copies one out
# of the bundle, and it must stay signed), then the bundle, which signs the
# launcher and seals the rest.
sign_bundle() {
  # Under the Hardened Runtime the arm64 updater is killed at startup with "Code
  # Signature Invalid / Invalid Page": the Dart runtime executes code from memory
  # not covered by the signature. allow-unsigned-executable-memory is the
  # narrowest entitlement that lets it start (allow-jit does not).
  cat > "$tmp/entitlements.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>com.apple.security.cs.allow-unsigned-executable-memory</key><true/>
</dict>
</plist>
PLIST
  plutil -lint "$tmp/entitlements.plist"

  sign --entitlements "$tmp/entitlements.plist" "$macos/morpheus_updater-x64" "$macos/morpheus_updater-arm64"
  sign "$app"
  codesign --verify --strict --verbose=2 "$app"
  codesign --verify --strict --verbose "$macos/morpheus_updater-x64" "$macos/morpheus_updater-arm64"
}

create_dmg() {
  hdiutil create -volname "Morpheus $CHANNEL" -srcfolder "$work/dmg" -ov -format UDZO "$dmg"
  [ -z "$identity" ] || sign "$dmg"
}

notarize_dmg() {
  local id status
  # --wait returns 0 even when Apple rejects the upload: check the status.
  xcrun notarytool submit "$dmg" "${notary_auth[@]}" --wait --timeout 30m --output-format json > "$tmp/notary.json"
  id=$(plutil -extract id raw "$tmp/notary.json")
  status=$(plutil -extract status raw "$tmp/notary.json")
  echo "Submission $id: $status"
  if [ "$status" != Accepted ]; then
    xcrun notarytool log "$id" "${notary_auth[@]}"
    die "notarization $status"
  fi
  # Attach the ticket to the DMG, so Gatekeeper accepts it offline too.
  xcrun stapler staple "$dmg"
  xcrun stapler validate "$dmg"
  spctl --assess --type open --context context:primary-signature --verbose "$dmg"
}

# --- Main -------------------------------------------------------------------

check_inputs
select_xcode
select_identity
[ "$notarize" = false ] || select_notary_credentials

step "Morpheus $CHANNEL $version, Xcode $xcode_version, signed by ${identity:-ad-hoc}"
rm -rf "$work"
build_executables
compile_icon
write_info_plist

step "Signature"
sign_bundle

step "DMG"
create_dmg

if [ "$notarize" = true ]; then
  step "Notarization"
  notarize_dmg
elif [ -n "$identity" ]; then
  warn "the DMG is not notarized"
fi

step "Done: $PWD/$dmg"
