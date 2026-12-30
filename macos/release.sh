#!/bin/sh
# Makes the disk image that people download, in dist/. It publishes nothing.
#
# Apple has to know who made it, or macOS refuses to open it. That takes a "Developer ID Application"
# certificate in the keychain and an App Store Connect API key, named by these variables:
#   ASC_KEY         path of the .p8 file
#   ASC_KEY_ID      its key ID
#   ASC_ISSUER_ID   the issuer ID shown above the list of keys
set -eu
cd "$(dirname "$0")/.."
: "${ASC_KEY:?}" "${ASC_KEY_ID:?}" "${ASC_ISSUER_ID:?}"
notarize() { xcrun notarytool submit "$1" --key "$ASC_KEY" --key-id "$ASC_KEY_ID" --issuer "$ASC_ISSUER_ID" --wait; }

./build.sh
version="$(sed -n 's/^ *version: "\(.*\)"/\1/p' macos/package.blood)"
image="dist/Teleskop-$version.dmg"
rm -rf dist
mkdir -p dist/image
macos/bundle/make_app.sh bin/teleskop dist/image/Teleskop.app
codesign --force --options runtime --timestamp --entitlements macos/bundle/entitlements.plist \
    --sign "Developer ID Application" dist/image/Teleskop.app

# The app is approved by itself first, so that it opens without internet once it's out of the image.
ditto -c -k --keepParent dist/image/Teleskop.app dist/app.zip
notarize dist/app.zip
xcrun stapler staple dist/image/Teleskop.app
rm dist/app.zip

ln -s /Applications dist/image/Applications
hdiutil create -quiet -volname Teleskop -srcfolder dist/image -format UDZO "$image"
codesign --timestamp --sign "Developer ID Application" "$image"
notarize "$image"
xcrun stapler staple "$image"
rm -rf dist/image

spctl --assess --type open --context context:primary-signature --verbose "$image"
shasum -a 256 "$image"
