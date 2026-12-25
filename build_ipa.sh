#!/bin/bash
# 豆豆视频 — 在 Mac 上出 IPA
#
# 出「未签名 IPA」（配合 Sideloadly / 爱思助手 / 轻松签 / AltStore 重签）：
#   bash build_ipa.sh
#
# 出「已签名 IPA」（需要证书 + Team）：
#   DEVELOPMENT_TEAM=你的TeamID BUNDLE_ID=com.yourname.doudouvideo bash build_ipa.sh
set -euo pipefail
cd "$(dirname "$0")"

SCHEME="DouDouVideo"
PROJECT="DouDouVideo.xcodeproj"
BUILD_DIR="build"
ARCHIVE="$BUILD_DIR/DouDouVideo.xcarchive"
IPA_DIR="$BUILD_DIR/ipa"

if [ ! -f "$PROJECT/project.pbxproj" ]; then
  echo "==> 未找到 Xcode 工程，使用 XcodeGen 生成"
  command -v xcodegen >/dev/null 2>&1 || brew install xcodegen
  xcodegen generate
fi

rm -rf "$ARCHIVE" "$IPA_DIR"
mkdir -p "$BUILD_DIR"

if [ "${UNSIGNED:-1}" = "1" ]; then
  echo "==> Archive（未签名 / Release / generic iOS）"
  xcodebuild \
    -project "$PROJECT" \
    -scheme "$SCHEME" \
    -configuration Release \
    -destination 'generic/platform=iOS' \
    -archivePath "$ARCHIVE" \
    CODE_SIGNING_ALLOWED=NO CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO \
    archive

  echo "==> 打包未签名 IPA"
  mkdir -p "$IPA_DIR/Payload"
  cp -R "$ARCHIVE/Products/Applications/$SCHEME.app" "$IPA_DIR/Payload/"
  (cd "$IPA_DIR" && zip -qry "../$SCHEME-unsigned.ipa" Payload)
  rm -rf "$IPA_DIR/Payload"

  echo "==> 完成：$BUILD_DIR/$SCHEME-unsigned.ipa"
  ls -lh "$BUILD_DIR/$SCHEME-unsigned.ipa"
  exit 0
fi

OPTIONAL=""
if [ -n "${DEVELOPMENT_TEAM:-}" ]; then
  OPTIONAL="$OPTIONAL DEVELOPMENT_TEAM=$DEVELOPMENT_TEAM"
fi
if [ -n "${BUNDLE_ID:-}" ]; then
  OPTIONAL="$OPTIONAL DOUDOU_BUNDLE_ID=$BUNDLE_ID PRODUCT_BUNDLE_IDENTIFIER=$BUNDLE_ID"
fi

echo "==> Archive（已签名 / Release / generic iOS）"
# shellcheck disable=SC2086
xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE" \
  -allowProvisioningUpdates \
  $OPTIONAL \
  archive

echo "==> 导出已签名 IPA"
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE" \
  -exportPath "$IPA_DIR" \
  -exportOptionsPlist ExportOptions.plist \
  -allowProvisioningUpdates

echo "==> 完成：$IPA_DIR/$SCHEME.ipa"
ls -lh "$IPA_DIR"
