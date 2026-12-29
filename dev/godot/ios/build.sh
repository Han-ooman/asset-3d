#!/bin/zsh
# Bangun BejanjangLok.framework (Godot + jembatan) dari template iOS resmi.
# Pakai: ios/build.sh <folder-hasil>. Butuh template iOS 4.8.stable terpasang.
set -euo pipefail
here=${0:A:h}; out=${1:A}/BejanjangLok.framework
tpl="$HOME/Library/Application Support/Godot/export_templates/4.8.stable/ios.zip"
tmp=$(mktemp -d); trap 'rm -rf $tmp' EXIT
unzip -q "$tpl" 'libgodot.ios.release.xcframework/ios-arm64/*' 'MoltenVK.xcframework/ios-arm64/*' 'AccessKit.xcframework/*' -d $tmp
rm -rf $out; mkdir -p $out
sdk=$(xcrun --sdk iphoneos --show-sdk-path)
access=($tmp/AccessKit.xcframework/ios-arm64/**/*.a(N))
xcrun --sdk iphoneos clang++ -target arm64-apple-ios15.5 -isysroot $sdk -std=gnu++17 -fobjc-arc -O2 -fvisibility=hidden \
	-dynamiclib -install_name @rpath/BejanjangLok.framework/BejanjangLok \
	$here/BejanjangLok.mm $tmp/libgodot.ios.release.xcframework/ios-arm64/libgodot.a $tmp/MoltenVK.xcframework/ios-arm64/libMoltenVK.a $access \
	-L$sdk/usr/lib/swift -Wl,-dead_strip -Wl,-exported_symbol,'_OBJC_CLASS_$_BejanjangLok' \
	-framework AudioToolbox -framework AVFoundation -framework CoreAudio -framework CoreGraphics -framework CoreHaptics \
	-framework CoreMedia -framework CoreMotion -framework CoreText -framework CoreVideo -framework Foundation -framework GameController \
	-framework IOSurface -framework Metal -framework QuartzCore -framework Security -framework UIKit -framework UniformTypeIdentifiers \
	-o $out/BejanjangLok
strip -x $out/BejanjangLok
cat > $out/Info.plist <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>BejanjangLok</string>
<key>CFBundleIdentifier</key><string>com.iamutaki.bejanjanglok</string>
<key>CFBundleName</key><string>BejanjangLok</string>
<key>CFBundlePackageType</key><string>FMWK</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>MinimumOSVersion</key><string>15.5</string>
<key>CFBundleSupportedPlatforms</key><array><string>iPhoneOS</string></array>
</dict></plist>
P
cp $here/../build/bejanjang_boot.pck $out/Runner.pck
ls -la $out
