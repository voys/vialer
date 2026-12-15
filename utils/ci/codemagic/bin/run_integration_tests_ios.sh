set -e # Ensures the script exits if any commands fail to execute

xcrun simctl shutdown all
# The device type comes from the runtime itself, since a new runtime on the build image
# can drop older iPhones and a hard-coded one then fails with "Incompatible device".
# Only a regular-sized Pro: falling back to any iPhone once picked the iPhone Duo, whose
# short screen breaks layouts the tests rely on. A new device can also ship its own runtime
# that supports only that device, so the newest runtime offering a Pro wins, not the newest.
iosRuntimes=$(xcrun simctl list runtimes --json | jq -c '
    [.runtimes[] | select(.platform == "iOS" and .isAvailable)
        | {identifier, version, iPhones: [.supportedDeviceTypes[]
            | select(.productFamily == "iPhone") | .identifier]}]')
# The iPhone 18 Pro simulator boots very slowly on Codemagic's M6 machines, so the
# iPhone 17 (same screen size as the 17 Pro) is preferred while it is available.
preferredDeviceType="com.apple.CoreSimulator.SimDeviceType.iPhone-17"
selection=$(jq -c --arg preferred "$preferredDeviceType" '
    [.[] | select(.iPhones | index($preferred))]
    | sort_by(.version | split(".") | map(tonumber))
    | last // empty
    | {runtimeId: .identifier, deviceType: $preferred}' \
    <<< "$iosRuntimes")
[ -n "$selection" ] || selection=$(jq -c '
    [.[] | .pros = [.iPhones[] | select(test("iPhone-([0-9]+-)?Pro$"))]
        | select(.pros | length > 0)]
    | sort_by(.version | split(".") | map(tonumber))
    | last // empty
    | {runtimeId: .identifier,
        deviceType: (.pros | sort_by(capture("iPhone-(?<n>[0-9]*)").n | tonumber? // 0) | last)}' \
    <<< "$iosRuntimes")
if [ -z "$selection" ]; then
    echo "🚨 No iOS runtime offers an iPhone Pro simulator, only:"
    jq -r '.[] | "\(.identifier): \(.iPhones | join(", "))"' <<< "$iosRuntimes"
    exit 1
fi
runtimeId=$(jq -r '.runtimeId' <<< "$selection")
deviceType=$(jq -r '.deviceType' <<< "$selection")
echo "📱 Creating a $deviceType simulator on $runtimeId"
testDevice=$(xcrun simctl create integration-test-simulator "$deviceType" "$runtimeId")


xcrun simctl bootstatus "$testDevice" -b &
bootStatusPid=$!

bootDeadline=$((SECONDS + 300))
while kill -0 "$bootStatusPid" 2>/dev/null; do
    if [ "$SECONDS" -ge "$bootDeadline" ]; then
        echo "🚨 Simulator $testDevice did not finish booting within 5 minutes"
        kill -9 "$bootStatusPid" 2>/dev/null || true
        exit 1
    fi
    sleep 5
done

if ! wait "$bootStatusPid"; then
    echo "🚨 Simulator $testDevice failed to boot"
    exit 1
fi

# The Podfile deletes the pods' privacy manifests on CI, which breaks the
# simulator build because the pod targets still list them as resources.
export KEEP_POD_PRIVACY_MANIFESTS=true
./utils/bin/run-integration-tests --device="$testDevice" --suite=without-incoming-calls
