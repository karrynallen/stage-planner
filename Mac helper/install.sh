#!/bin/zsh
# Builds the StageMotif helper into ~/Applications and makes it the app that opens dance files (.stageplan).
set -e
here="${0:A:h}"
appdir="${here:h}/"
out="$HOME/Applications/StageMotif.app"
tmp="$(mktemp -d)"
mkdir -p "$HOME/Applications"
sed "s|__APP_FOLDER__|$appdir|" "$here/Stage Planner.applescript" > "$tmp/helper.applescript"
rm -rf "$out"
rm -rf "$HOME/Applications/Stage Planner.app"   # this helper under its old name, built by an earlier run of this script
osacompile -o "$out" "$tmp/helper.applescript"
cp "$here/StageMotif.icns" "$out/Contents/Resources/applet.icns"   # the StageMotif app icon
pl="$out/Contents/Info.plist"; PB=/usr/libexec/PlistBuddy
$PB -c "Delete :CFBundleIdentifier" "$pl" 2>/dev/null || true
$PB -c "Add :CFBundleIdentifier string local.stage-planner.opener" "$pl"
$PB -c "Delete :CFBundleDocumentTypes" "$pl" 2>/dev/null || true
$PB -c "Delete :UTExportedTypeDeclarations" "$pl" 2>/dev/null || true
$PB -c "Add :UTExportedTypeDeclarations array" "$pl"
$PB -c "Add :UTExportedTypeDeclarations:0 dict" "$pl"
$PB -c "Add :UTExportedTypeDeclarations:0:UTTypeIdentifier string local.stage-planner.dance" "$pl"
$PB -c "Add :UTExportedTypeDeclarations:0:UTTypeDescription string Dance" "$pl"
$PB -c "Add :UTExportedTypeDeclarations:0:UTTypeConformsTo array" "$pl"
$PB -c "Add :UTExportedTypeDeclarations:0:UTTypeConformsTo:0 string public.data" "$pl"
$PB -c "Add :UTExportedTypeDeclarations:0:UTTypeTagSpecification dict" "$pl"
$PB -c "Add :UTExportedTypeDeclarations:0:UTTypeTagSpecification:public.filename-extension array" "$pl"
$PB -c "Add :UTExportedTypeDeclarations:0:UTTypeTagSpecification:public.filename-extension:0 string stageplan" "$pl"
$PB -c "Add :CFBundleDocumentTypes array" "$pl"
$PB -c "Add :CFBundleDocumentTypes:0 dict" "$pl"
$PB -c "Add :CFBundleDocumentTypes:0:CFBundleTypeName string Dance" "$pl"
$PB -c "Add :CFBundleDocumentTypes:0:CFBundleTypeRole string Editor" "$pl"
$PB -c "Add :CFBundleDocumentTypes:0:LSHandlerRank string Owner" "$pl"
$PB -c "Add :CFBundleDocumentTypes:0:LSItemContentTypes array" "$pl"
$PB -c "Add :CFBundleDocumentTypes:0:LSItemContentTypes:0 string local.stage-planner.dance" "$pl"
codesign --force --sign - "$out"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$out"
rm -rf "$tmp"
echo "Installed $out"
