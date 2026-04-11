#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="QuickMemo"
APP_DIR=".build/${APP_NAME}.app"
DMG_PATH=".build/${APP_NAME}.dmg"
STAGING_DIR=".build/dmg-staging"

./scripts/build-app.sh

echo "Ad-hoc signing ${APP_DIR}..."
codesign --force --deep --sign - "${APP_DIR}"
codesign --verify --verbose "${APP_DIR}"

echo "Staging ${STAGING_DIR}..."
rm -rf "${STAGING_DIR}" "${DMG_PATH}"
mkdir -p "${STAGING_DIR}"
cp -R "${APP_DIR}" "${STAGING_DIR}/"
ln -s /Applications "${STAGING_DIR}/Applications"

echo "Creating ${DMG_PATH}..."
hdiutil create \
    -volname "${APP_NAME}" \
    -srcfolder "${STAGING_DIR}" \
    -ov \
    -format UDZO \
    "${DMG_PATH}"

rm -rf "${STAGING_DIR}"

echo "Done: ${DMG_PATH}"
echo ""
echo "Note: this DMG is unsigned. On first launch users must right-click"
echo "the app and choose 'Open' to bypass Gatekeeper."
