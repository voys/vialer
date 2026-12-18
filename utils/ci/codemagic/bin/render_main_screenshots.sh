#!/bin/bash

# Renders the bare Android phone screens of every brand as they are on main,
# and zips them with this build's own into screenshots/comparison.zip, as
# <brand>/main/ and <brand>/branch/, with main's commit in main_commit.
#
# This build's screens come from the collages, so run it after those.

set -e

cd "$(dirname "$0")/../../../.."

ROOT=$PWD
BRANDS="vialer voys verbonden annabel"
SET=raw_android_phone
MAIN=$(mktemp -d)
COMPARISON=$(mktemp -d)

git fetch --depth=1 origin main
git archive FETCH_HEAD | tar -x -C "$MAIN"
git rev-parse --short FETCH_HEAD > "$COMPARISON/main_commit"

cp .env "$MAIN/"

(
    cd "$MAIN"
    flutter packages pub get
    . utils/bin/pigeon.sh
    . utils/bin/strings.sh

    # Straight to the export rather than through utils/bin/screenshots, which
    # can't narrow it down to one set.
    for brand in $BRANDS; do
        echo "📸 $brand on main"
        flutter test screenshots/export_screenshots.dart \
            --dart-define-from-file="brands/$brand.json" \
            --dart-define=PLATFORM=android \
            --dart-define=LANGUAGES=en \
            --dart-define=APPEARANCES=light \
            --dart-define=SETS="$SET"
    done
)

# A brand that only exists on one side is left out of that side.
for brand in $BRANDS; do
    mkdir -p "$COMPARISON/$brand"
    if [ -d "$MAIN/screenshots/output/$brand/en/$SET" ]; then
        cp -R "$MAIN/screenshots/output/$brand/en/$SET" "$COMPARISON/$brand/main"
    fi
    if [ -d "screenshots/output/$brand/en/$SET" ]; then
        cp -R "screenshots/output/$brand/en/$SET" "$COMPARISON/$brand/branch"
    fi
done

rm -f screenshots/comparison.zip
(cd "$COMPARISON" && zip -qr "$ROOT/screenshots/comparison.zip" .)

echo "🗜️  $ROOT/screenshots/comparison.zip"
