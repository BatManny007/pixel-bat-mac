#!/bin/zsh
# Builds "build/Pixel Bat.app" for Apple silicon and Intel, macOS 14 and later.
#   --install  also copies it to ~/Applications and opens it
#   --art      first redraws sprites.json from gen/ (needs Node 22.6 or later)
set -e
cd "${0:A:h}"
[[ " $* " == *" --art "* ]] && node --experimental-strip-types --no-warnings gen/export.mjs sprites.json
APP="build/Pixel Bat.app"
rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
for arch in arm64 x86_64; do
  swiftc -O -swift-version 5 -target $arch-apple-macos14.0 main.swift -o build/PixelBat-$arch
done
lipo -create build/PixelBat-* -output "$APP/Contents/MacOS/PixelBat"
rm build/PixelBat-*
cp Info.plist "$APP/Contents/"
cp sprites.json AppIcon.icns "$APP/Contents/Resources/"
codesign --force --sign - "$APP"
echo "Built $APP"
if [[ " $* " == *" --install "* ]]; then
  mkdir -p ~/Applications
  pkill -x PixelBat && sleep 1 || true
  ditto "$APP" ~/Applications/"Pixel Bat.app"
  open ~/Applications/"Pixel Bat.app"
  echo "Installed in ~/Applications"
fi
