#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$ROOT/build"
ARCHIVE="$BUILD_DIR/ZypherCheat-original-identity.xcarchive"
IPA="$BUILD_DIR/ZypherCheat-unsigned.ipa"

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"
command -v xcodebuild >/dev/null || { echo 'xcodebuild is required on macOS' >&2; exit 127; }

SCHEME="$(xcodebuild -list -project "$ROOT/ThreeOneOSFive.xcodeproj" 2>/dev/null | awk '/Schemes:/{flag=1;next}/^$/{flag=0}flag' | sed 's/^[[:space:]]*//' | head -n 1)"
SCHEME="${SCHEME:-ThreeOneOSFive}"

xcodebuild \
  -project "$ROOT/ThreeOneOSFive.xcodeproj" \
  -scheme "$SCHEME" \
  -configuration Release \
  -sdk iphoneos \
  -archivePath "$ARCHIVE" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY='' \
  AD_HOC_CODE_SIGNING_ALLOWED=NO \
  archive

APP="$(find "$ARCHIVE/Products/Applications" -maxdepth 1 -type d -name '*.app' -print -quit)"
test -d "$APP"

APP_NAME="$(basename "$APP" .app)"
PATCH_DIR="$APP/Patches"
mkdir -p "$PATCH_DIR"
for package in "$APP"/*.3105; do
  [ -e "$package" ] || continue
  mv "$package" "$PATCH_DIR/"
done

if [[ -f "$ROOT/ThreeOneOSFive/DynamicAssets.json" && ! -f "$APP/DynamicAssets.json" ]]; then
  cp "$ROOT/ThreeOneOSFive/DynamicAssets.json" "$APP/DynamicAssets.json"
fi

/usr/libexec/PlistBuddy -c "Set :CFBundleExecutable $APP_NAME" "$APP/Info.plist" || true
/usr/libexec/PlistBuddy -c "Set :CFBundlePackageType APPL" "$APP/Info.plist" || true

mkdir -p "$BUILD_DIR/Payload"
cp -R "$APP" "$BUILD_DIR/Payload/"
(
  cd "$BUILD_DIR"
  /usr/bin/zip -qry "$IPA" Payload
  rm -rf Payload
)
echo "$IPA"
