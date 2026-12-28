#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CREATOR_APP="${CREATOR_APP:-/Applications/CocosCreator.app}"
CC="$CREATOR_APP/Contents/Resources/cocos2d-x"
TPL="$CC/templates/js-template-link"
OUT="$ROOT/build"
BUILD="$OUT/ios"

echo "==> 检查引擎目录: $CC"
[ -d "$CC/build/cocos2d_libs.xcodeproj" ] || { echo "找不到 cocos2d_libs.xcodeproj"; exit 1; }
[ -d "$TPL/frameworks/runtime-src/proj.ios_mac" ] || { echo "找不到 js-template-link iOS 模板"; exit 1; }

echo "==> 组装 build/ios 根目录"
rm -rf "$BUILD"
mkdir -p "$BUILD/res"
cp -R "$ROOT/game/." "$BUILD/"

echo "==> 拷入 Creator 原生模板"
mkdir -p "$BUILD/frameworks/runtime-src"
cp -R "$TPL/frameworks/runtime-src/Classes"    "$BUILD/frameworks/runtime-src/Classes"
cp -R "$TPL/frameworks/runtime-src/proj.ios_mac" "$BUILD/frameworks/runtime-src/proj.ios_mac"
cp "$CC/cocos/scripting/js-bindings/manual/jsb_module_register.cpp" \
   "$BUILD/frameworks/runtime-src/Classes/jsb_module_register.cpp"

IOS="$BUILD/frameworks/runtime-src/proj.ios_mac/ios"
cp "$ROOT/overlay/AppController.mm" "$IOS/AppController.mm"
cp "$ROOT/overlay/AppController.h"  "$IOS/AppController.h"
cp "$ROOT/overlay/Info.plist"       "$IOS/Info.plist"

echo "==> 补 COCOS_X_ROOT 到 xcconfig"
for f in "$IOS/UserConfigIOS.debug.xcconfig" "$IOS/UserConfigIOS.release.xcconfig"; do
  if ! grep -q '^COCOS_X_ROOT' "$f"; then
    printf 'COCOS_X_ROOT = %s\n' "$CC" | cat - "$f" > "$f.tmp"
    mv "$f.tmp" "$f"
  fi
done

echo "==> xcodebuild（未签名 Release）"
cd "$BUILD/frameworks/runtime-src/proj.ios_mac"
xcodebuild \
  -project HelloJavascript.xcodeproj \
  -target HelloJavascript-mobile \
  -configuration Release \
  -sdk iphoneos \
  ENABLE_BITCODE=NO \
  IPHONEOS_DEPLOYMENT_TARGET=12.0 \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGN_ENTITLEMENTS="" \
  DEVELOPMENT_TEAM="" \
  build 2>&1 | tee "$OUT/xcodebuild.log"

APP="$(find "$BUILD/frameworks/runtime-src/proj.ios_mac/build" -maxdepth 4 -type d -name '*.app' | head -1)"
if [ -z "$APP" ]; then
  APP="$(find "$BUILD" -type d -name '*.app' | head -1)"
fi
[ -n "$APP" ] || { echo "没找到编译出的 .app"; exit 1; }
echo "==> 产出 app: $APP"

echo "==> 打包 IPA"
rm -rf "$OUT/Payload"
mkdir -p "$OUT/Payload"
cp -R "$APP" "$OUT/Payload/DragonClash.app"

BIN="$OUT/Payload/DragonClash.app/HelloJavascript-mobile"
if [ -f "$BIN" ]; then
  if command -v ldid >/dev/null 2>&1; then
    echo "==> ldid ad-hoc 签名"
    ldid -S"$ROOT/overlay/entitlements.plist" "$BIN"
  else
    codesign -s - --force --deep "$OUT/Payload/DragonClash.app" || true
  fi
fi

cd "$OUT"
rm -f DragonClash.ipa
zip -qry DragonClash.ipa Payload
echo "==> 完成: $OUT/DragonClash.ipa"
