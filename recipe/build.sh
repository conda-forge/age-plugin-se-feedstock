#!/usr/bin/env bash
set -euo pipefail

# Post-quantum support is only compiled in with Swift >= 6.2 (Xcode 26). If the
# default Xcode is older, switch to an installed Xcode 26 if there is one.
if ! swift --version 2>&1 | grep -Eq 'Swift version (6\.([2-9]|[1-9][0-9])|[7-9]\.)'; then
  for xcode in $(ls -d /Applications/Xcode_26*.app /Applications/Xcode-26*.app 2>/dev/null | sort -rV); do
    export DEVELOPER_DIR="${xcode}/Contents/Developer"
    break
  done
fi
swift --version
if ! swift --version 2>&1 | grep -Eq 'Swift version (6\.([2-9]|[1-9][0-9])|[7-9]\.)'; then
  echo "Swift >= 6.2 (Xcode 26) is required" >&2
  exit 1
fi

# Use the macOS SDK of the selected Xcode, not one set by the conda environment.
unset SDKROOT

# Build for the target platform explicitly, so that osx-64 can be built on an
# arm64 runner.
case "${target_platform}" in
  osx-64) swift_arch=x86_64 ;;
  osx-arm64) swift_arch=arm64 ;;
  *) echo "Unsupported target platform: ${target_platform}" >&2; exit 1 ;;
esac
swift_flags=(-c release --disable-sandbox --triple "${swift_arch}-apple-macosx26.0")

swift build "${swift_flags[@]}"
install -d "${PREFIX}/bin"
install "$(swift build "${swift_flags[@]}" --show-bin-path)/age-plugin-se" "${PREFIX}/bin/"

install -d "${PREFIX}/share/man/man1"
sed "s/@VERSION@/${PKG_VERSION}/g" Documentation/age-plugin-se.1.scd | scdoc > "${PREFIX}/share/man/man1/age-plugin-se.1"
