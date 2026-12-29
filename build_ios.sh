#!/bin/bash
# 在 Mac 上一键真编译（不需要 Apple 开发者账号与签名证书）
set -o pipefail
cd "$(dirname "$0")"
xcodebuild -project ChineseTable.xcodeproj \
  -scheme ChineseTable \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  build 2>&1 | tee build.log
