#!/usr/bin/env bash
# Generates ios/ExportOptions-ci.plist for `flutter build ipa` on CI (Codemagic, GHA).
set -euo pipefail

BUNDLE_ID="${1:-com.waynoh.app}"
TEAM_ID="${2:-WTH9M37TSZ}"
OUT_PLIST="${3:-$(dirname "$0")/ExportOptions-ci.plist}"
PROFILES_DIR="${HOME}/Library/MobileDevice/Provisioning Profiles"

if [[ ! -d "$PROFILES_DIR" ]]; then
  echo "No provisioning profiles directory: $PROFILES_DIR"
  exit 1
fi

FOUND_NAME=""
for mp in "${PROFILES_DIR}"/*.mobileprovision; do
  [[ -f "$mp" ]] || continue
  security cms -D -i "$mp" > /tmp/cm_profile.plist 2>/dev/null || continue
  APP_ID=$(/usr/libexec/PlistBuddy -c 'Print Entitlements:application-identifier' /tmp/cm_profile.plist 2>/dev/null || true)
  if [[ "$APP_ID" == "${TEAM_ID}.${BUNDLE_ID}" ]] || [[ "$APP_ID" == *".${BUNDLE_ID}" ]] || [[ "$APP_ID" == "$BUNDLE_ID" ]]; then
    FOUND_NAME=$(/usr/libexec/PlistBuddy -c 'Print Name' /tmp/cm_profile.plist)
    break
  fi
done

if [[ -z "$FOUND_NAME" ]]; then
  echo "No provisioning profile found for bundle id: $BUNDLE_ID (team $TEAM_ID)"
  echo "Run Codemagic xcode-project use-profiles first, or upload an App Store profile for this bundle id."
  exit 1
fi

echo "Using provisioning profile name: $FOUND_NAME"

# shellcheck disable=SC2086
cat > "$OUT_PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key>
  <string>app-store</string>
  <key>signingStyle</key>
  <string>manual</string>
  <key>teamID</key>
  <string>${TEAM_ID}</string>
  <key>signingCertificate</key>
  <string>Apple Distribution</string>
  <key>provisioningProfiles</key>
  <dict>
    <key>${BUNDLE_ID}</key>
    <string>${FOUND_NAME}</string>
  </dict>
</dict>
</plist>
EOF

echo "Wrote $OUT_PLIST"
