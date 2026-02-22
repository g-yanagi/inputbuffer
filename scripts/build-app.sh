#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="InputBuffer"
APP_DIR=".build/${APP_NAME}.app"
CONTENTS_DIR="${APP_DIR}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"

echo "Building ${APP_NAME}..."
swift build -c release

echo "Creating ${APP_DIR}..."
rm -rf "${APP_DIR}"
mkdir -p "${MACOS_DIR}"

cp Resources/Info.plist "${CONTENTS_DIR}/Info.plist"
cp ".build/release/${APP_NAME}" "${MACOS_DIR}/${APP_NAME}"

echo "Done: ${APP_DIR}"
echo "  open ${APP_DIR}"
