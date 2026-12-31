#!/bin/bash
# Build ClipMenu.app for Apple silicon with only the Command Line Tools (no Xcode).
# Result: build/ClipMenu.app and build/ClipMenu.zip
#
# Set CODESIGN_IDENTITY to sign with a real certificate instead of ad hoc.

set -euo pipefail
cd "$(dirname "$0")/.."

MIN_OS=13.0
OUT=build
OBJ=$OUT/obj
APP=$OUT/ClipMenu.app
RES=$APP/Contents/Resources
TARGET="arm64-apple-macos$MIN_OS"

rm -rf "$APP" "$OBJ" "$OUT/ClipMenu.zip"
mkdir -p "$OBJ" "$APP/Contents/MacOS" "$RES"

echo "Compiling"
INCLUDES=(-ICompat)
while IFS= read -r dir; do INCLUDES+=("-I$dir"); done < <(find Source -type d)
export TARGET OBJ
find Source Compat -name '*.m' -print0 | xargs -0 -P "$(sysctl -n hw.ncpu)" -I{} sh -c '
	src=$1; shift
	exec clang -target "$TARGET" -Os -std=gnu99 -fno-objc-arc -w \
		-Werror=objc-method-access -Werror=implicit-function-declaration \
		-include ClipMenu_Prefix.pch "$@" -c "$src" -o "$OBJ/$(basename "$src" .m).o"
' _ {} "${INCLUDES[@]}"
clang -target "$TARGET" "$OBJ"/*.o -o "$APP/Contents/MacOS/ClipMenu" \
	-framework Cocoa -framework Carbon -framework WebKit -framework CoreData -framework ServiceManagement

echo "Building resources"
clang -fobjc-arc -framework Foundation -framework CoreData script/make_mom.m -o "$OBJ/make_mom"
"$OBJ/make_mom" "$RES/Snippets.mom"

for lproj in English.lproj Japanese.lproj; do
	mkdir -p "$RES/$lproj"
	cp "$lproj"/*.strings "$RES/$lproj/"
	for xib in "$lproj"/*.xib; do
		python3 script/xib2nib.py "$xib" "$RES/$lproj/$(basename "$xib" .xib).nib"
	done
done

find resource -path resource/script -prune -o -type f ! -name '.*' -exec cp {} "$RES/" \;
cp -R resource/script "$RES/script"

PLIST=$APP/Contents/Info.plist
sed -e 's/\${EXECUTABLE_NAME}/ClipMenu/' -e 's/\${PRODUCT_NAME}/ClipMenu/' Info.plist > "$PLIST"
plutil -remove LSMinimumSystemVersionByArchitecture "$PLIST"
plutil -replace LSMinimumSystemVersion -string "$MIN_OS" "$PLIST"
printf 'APPL????' > "$APP/Contents/PkgInfo"

echo "Signing"
codesign --force --sign "${CODESIGN_IDENTITY:--}" "$APP"
codesign --verify --strict "$APP"
ditto -c -k --keepParent "$APP" "$OUT/ClipMenu.zip"
rm -rf "$OBJ"

echo "Built $APP"
