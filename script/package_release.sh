#!/usr/bin/env bash
set -euo pipefail

APP_NAME="Luma"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${VERSION:-$(awk '$1 == "MARKETING_VERSION:" { print $2; exit }' "$ROOT_DIR/project.yml")}"
RELEASE_LABEL="${RELEASE_LABEL:-$VERSION}"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
DERIVED_DATA="$ROOT_DIR/DerivedData"
DIST_DIR="$ROOT_DIR/dist"
APP_PATH="$DERIVED_DATA/Build/Products/Release/$APP_NAME.app"
ZIP_PATH="$DIST_DIR/$APP_NAME-$RELEASE_LABEL-arm64.zip"
DMG_PATH="$DIST_DIR/$APP_NAME-$RELEASE_LABEL-arm64.dmg"
SIGN_IDENTITY="${CODE_SIGN_IDENTITY:--}"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ||
   [[ ! "$RELEASE_LABEL" =~ ^[0-9][0-9A-Za-z.+-]*$ ]] ||
   [[ ! "$BUILD_NUMBER" =~ ^[0-9]+$ ]]; then
  echo "Invalid VERSION, RELEASE_LABEL, or BUILD_NUMBER" >&2
  exit 1
fi

# Ad-hoc signing (-) cannot use a secure timestamp; Developer ID notarization requires one.
if [[ "$SIGN_IDENTITY" == "-" ]]; then
  TIMESTAMP_FLAG="--timestamp=none"
else
  TIMESTAMP_FLAG="--timestamp"
fi

cd "$ROOT_DIR"

swift script/generate_icon.swift
xcodegen generate

mkdir -p "$DIST_DIR"
STAGING_DIR="$(mktemp -d "${TMPDIR:-/tmp}/luma-package.XXXXXX")"

xcodebuild \
  -project "$ROOT_DIR/$APP_NAME.xcodeproj" \
  -scheme "$APP_NAME" \
  -configuration Release \
  -derivedDataPath "$DERIVED_DATA" \
  -destination 'platform=macOS,arch=arm64' \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="$SIGN_IDENTITY" \
  MARKETING_VERSION="$VERSION" \
  CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
  ARCHS=arm64 \
  ONLY_ACTIVE_ARCH=YES \
  build

if [[ ! -d "$APP_PATH" ]]; then
  echo "Expected app not found: $APP_PATH" >&2
  exit 1
fi

# Keep the upstream MIT notice with every binary distribution.
cp "$ROOT_DIR/LICENSE" "$APP_PATH/Contents/Resources/LICENSE.txt"
cp "$ROOT_DIR/NOTICE.md" "$APP_PATH/Contents/Resources/NOTICE.md"
/usr/libexec/PlistBuddy -c "Set :LumaReleaseLabel $RELEASE_LABEL" "$APP_PATH/Contents/Info.plist" 2>/dev/null ||
  /usr/libexec/PlistBuddy -c "Add :LumaReleaseLabel string $RELEASE_LABEL" "$APP_PATH/Contents/Info.plist"

codesign --force --deep --options runtime "$TIMESTAMP_FLAG" --sign "$SIGN_IDENTITY" "$APP_PATH"
codesign --verify --deep --strict "$APP_PATH"
[[ "$(lipo -archs "$APP_PATH/Contents/MacOS/$APP_NAME")" == "arm64" ]]

ditto -c -k --sequesterRsrc --keepParent "$APP_PATH" "$ZIP_PATH"

cp -R "$APP_PATH" "$STAGING_DIR/"
cp "$ROOT_DIR/LICENSE" "$STAGING_DIR/LICENSE.txt"
cp "$ROOT_DIR/NOTICE.md" "$STAGING_DIR/NOTICE.md"
ln -s /Applications "$STAGING_DIR/Applications"
hdiutil create \
  -volname "$APP_NAME" \
  -srcfolder "$STAGING_DIR" \
  -ov \
  -format UDZO \
  "$DMG_PATH"

unzip -tq "$ZIP_PATH"
hdiutil verify "$DMG_PATH"
cp "$ROOT_DIR/LICENSE" "$DIST_DIR/LICENSE.txt"
cp "$ROOT_DIR/NOTICE.md" "$DIST_DIR/NOTICE.md"
(
  cd "$DIST_DIR"
  shasum -a 256 "$APP_NAME-$RELEASE_LABEL-arm64.zip" "$APP_NAME-$RELEASE_LABEL-arm64.dmg" LICENSE.txt NOTICE.md > checksums.txt
)

echo "$ZIP_PATH"
echo "$DMG_PATH"
