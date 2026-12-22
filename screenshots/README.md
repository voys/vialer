# Screenshots

Renders the real app screens, filled with invented data, without a device or
simulator. They are the App Store and Play Store screenshots, and show which
screens look different from main on merge requests that can change them.

```bash
utils/bin/screenshots                    # every brand, platform and language
utils/bin/screenshots --brand=voys       # one brand
utils/bin/screenshots --platform=ios     # only the iOS or Android sets
utils/bin/screenshots --language=en,nl   # only these languages
utils/bin/screenshots --appearance=dark  # light (the default), dark or light,dark
utils/bin/screenshots --collages-only    # only the collages, in English
```

Output lands in `screenshots/output/<brand>/<language>/<set>/`, and all of it
zipped in `screenshots/screenshots.zip`. Each store size comes framed on the
brand's colour, and as a `raw_` set of the bare screen at the size the store
expects. Each brand also gets `collage_<brand>_ios.png` and
`collage_<brand>_android.png`, every bare screen of that platform on one image.
With `--appearance=dark` they come in dark mode too, in `<set>_dark/` and
`collage_<brand>_<platform>_dark.png`.

It needs macOS: the iOS sets are set in San Francisco, read from
`/System/Library/Fonts`, and the Android sets in the Roboto that comes with the
Flutter SDK.

## Store screenshots

Every push to `main` renders all of them on Codemagic's
`generate-store-screenshots` workflow. Download `screenshots.zip` from that
build's artefacts on Codemagic.

## Comparing screenshots on merge requests

The `compare-screenshots` job runs the Codemagic workflow of the same name and
posts a thread on the merge request. It says which bare Android phone screens
look different from main, with the changes marked, and holds all the collages.
With differences it stays open for someone to resolve, without it is resolved
straight away. Later pipelines update the same thread.

The job only runs when files change that can affect the screens. They are
compared with main as it was where the branch started, rendered in the same
build by `render_screenshots_to_compare.sh`.

## How it works

The export is a widget test, `export_screenshots.dart`, run once per brand,
with a test file per platform. It starts the app's own dependencies, then swaps
the repositories that would reach the network, the phone or the VoIP library
for the fakes in `src/fakes.dart`. The screens and their cubits are the app's
own, so the images follow the app as it changes. A screen that starts depending
on something new fails the export with the repository method that needs faking.

The navigation bar is copied from `MainPage` into `src/navigation_shell.dart`,
because `MainPage` itself starts the websocket, surveys and update checks.
Change that copy along with `MainPage`.

## Changing what they show

Edit `demo_data.dart` for the data and `screens.dart` for which screens are
taken. Everything shown is invented and must stay that way, since these images
are published. Every mobile number is the one fake number, `+31612345678`.

The app's text comes from its own translations, in every language it supports.

A screenshot can tap or type once its screen has settled, with `then`, for
what is only reached that way, such as a dialog or a settings sub page. One
that only exists on one platform, such as the Android permissions in the
onboarding, names it with `platform`.

Text whose style names no font family, such as a `RichText` without a style,
gets the platform's system font from `ScreenshotBinding`, as `flutter test`
would draw it as boxes. Emoji still are boxes, such as the flag in front of a
phone number.
