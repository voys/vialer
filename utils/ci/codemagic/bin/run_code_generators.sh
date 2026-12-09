set -e
cp pubspec.lock pubspec_before.lock
flutter packages pub get
if ! diff pubspec.lock pubspec_before.lock ; then
    echo "===ERROR==="
    echo "Your commit should include changes to pubspec.lock after running: flutter pub get"
    exit 1
fi

. "$CM_BUILD_DIR"/utils/bin/pigeon.sh
. "$CM_BUILD_DIR"/utils/bin/strings.sh
flutter config --enable-swift-package-manager
# Keeps Xcode's Swift package checkouts in a folder Codemagic caches, otherwise
# the large Linphone and Sentry binaries are downloaded again on every build.
defaults write com.apple.dt.Xcode IDEClonedSourcePackagesDirPathOverride -string "$HOME/spm_cache"
