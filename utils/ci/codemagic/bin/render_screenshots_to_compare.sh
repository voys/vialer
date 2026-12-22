#!/bin/bash

# Renders this branch's collages, and at the same time the screens as they were
# on main where the branch started. The bare Android phone screens of both are
# zipped into screenshots/comparison.zip, as <brand>/main/ and <brand>/branch/, with
# that commit in main_commit and how many commits main has had since in
# main_behind.

set -e

cd "$(dirname "$0")/../../../.."

ROOT=$PWD
SET=raw_android_phone
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
MAIN=$WORK/main
COMPARISON=$WORK/comparison
mkdir "$MAIN" "$COMPARISON"

render_main() {
    # From where this branch started, so changes that reached main since don't
    # show up as this branch's own. Finding that needs the full history.
    if [ "$(git rev-parse --is-shallow-repository)" = true ]; then
        git fetch --unshallow origin
    fi
    git fetch origin main
    base=$(git merge-base FETCH_HEAD HEAD)
    git archive "$base" | tar -x -C "$MAIN"
    git rev-parse --short "$base" > "$COMPARISON/main_commit"
    git rev-list --count HEAD..FETCH_HEAD > "$COMPARISON/main_behind"

    cp .env "$MAIN/"
    cd "$MAIN"
    flutter packages pub get
    . utils/bin/pigeon.sh
    . utils/bin/strings.sh

    # Main's own script, as how it renders can differ from this branch's.
    utils/bin/screenshots --platform=android --collages-only
}

# A brand that only exists on one side is left out of the other.
collect() {
    for screens in "$1"/screenshots/output/*/en/$SET; do
        [ -d "$screens" ] || continue
        brand=$(basename "$(dirname "$(dirname "$screens")")")
        mkdir -p "$COMPARISON/$brand"
        cp -R "$screens" "$COMPARISON/$brand/$2"
    done
}

rm -f screenshots/comparison.zip

render_main > "$WORK/main.log" 2>&1 &
main=$!

utils/bin/screenshots --collages-only --appearance=light,dark

main_failed=""
wait "$main" || main_failed=true
echo "📸 main"
cat "$WORK/main.log"

# The collages are still posted then, just not compared.
if [ -n "$main_failed" ]; then
    echo "🚨 Failed to render main's screenshots, so there is nothing to compare with"
    exit 0
fi

collect "$MAIN" main
collect "$ROOT" branch
(cd "$COMPARISON" && zip -qr "$ROOT/screenshots/comparison.zip" .)

echo "🗜️  $ROOT/screenshots/comparison.zip"
