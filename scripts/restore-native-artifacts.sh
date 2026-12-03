#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
mkdir -p app/libs third_party
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# Xray: exact version already documented by MAE_ARCHITECTURE.md.
curl --fail --location --retry 3 --retry-all-errors \
  "https://github.com/2dust/AndroidLibXrayLite/releases/download/v26.3.27/libv2ray.aar" \
  -o "$tmp/libv2ray.aar"
echo "aac45dfc31e8c85fce14641afac9a1747fc88938bcf4bcaa5de005147880baa9  $tmp/libv2ray.aar" | sha256sum --check
install -m 0644 "$tmp/libv2ray.aar" app/libs/libv2ray.aar

# Windscribe WSNet: immutable official Android-App source commit, checksum recorded in
# third_party/windscribe/README.md.
curl --fail --location --retry 3 --retry-all-errors \
  "https://raw.githubusercontent.com/Windscribe/Android-App/2c585dd5979ba93655853d56d849ed8ad2c964cb/base/src/main/libs/wsnet.aar" \
  -o "$tmp/wsnet.aar"
echo "5b0145d526aa10f6b7ec094639bfc8dc2f187d76d1b70915cf4da4802b822f11  $tmp/wsnet.aar" | sha256sum --check
install -m 0644 "$tmp/wsnet.aar" app/libs/wsnet.aar

# Psiphon: official v2.0.39 Android library archive. Keep the pristine AAR in third_party;
# repackage it into app/libs so its gomobile runtime does not collide with Xray's.
curl --fail --location --retry 3 --retry-all-errors \
  "https://github.com/Psiphon-Labs/psiphon-tunnel-core/releases/download/v2.0.39/Psiphon-Android-Library.zip" \
  -o "$tmp/psiphon-android.zip"
echo "51f07acfd548e468d9edc9fe1818c110cd021508d506bfe3dfb33f5e54dd79b3  $tmp/psiphon-android.zip" | sha256sum --check
mkdir "$tmp/psiphon"
unzip -q "$tmp/psiphon-android.zip" -d "$tmp/psiphon"
mapfile -d '' psiphon_aars < <(find "$tmp/psiphon" -type f -iname '*psiphon*.aar' -print0)
if [ "${#psiphon_aars[@]}" -ne 1 ]; then
  echo "Expected exactly one Psiphon AAR in the pinned upstream archive; found ${#psiphon_aars[@]}." >&2
  find "$tmp/psiphon" -type f | sort >&2
  exit 1
fi
install -m 0644 "${psiphon_aars[0]}" third_party/psiphontunnel-2.0.39.aar
install -m 0644 "${psiphon_aars[0]}" app/libs/psiphontunnel-2.0.39.aar
python3 scripts/repackage-psiphon-aar.py app/libs/psiphontunnel-2.0.39.aar
rm app/libs/psiphontunnel-2.0.39.aar

echo "Native SDKs restored and verified:"
sha256sum app/libs/libv2ray.aar app/libs/wsnet.aar third_party/psiphontunnel-2.0.39.aar app/libs/psiphontunnel-2.0.39-ns.aar
