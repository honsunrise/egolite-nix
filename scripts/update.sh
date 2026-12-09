#!/usr/bin/env bash
# Refresh pin.nix for the ego lite DMG.
#
# The vendor replaces this URL in place and CloudFront edges can answer with an
# older object than the metadata describes, so the pin carries two things taken
# from the CDN itself plus one verification:
#
#   version  x-amz-meta-omaha-version plus the first 12 hex chars of the
#            advertised sha256, so a same-version rebuild still moves the pin
#   hash     the advertised sha256, converted to SRI
#   verify   nix store prefetch-file --expected-hash must resolve that content,
#            which also populates the store for the package build
#
# Any disagreement between the advertised sha256 and the served bytes fails
# closed: propagation may still be in flight, and pinning either value would be
# a guess. The scheduled workflow reruns this later.
set -euo pipefail

url=https://cdn.ego.app/setup/macos/arm64/egolite-Y7MbxKIuhzFB.dmg
name=egolite-Y7MbxKIuhzFB.dmg
pin_file=$(cd "$(dirname "$0")/.." && pwd)/pin.nix
attempts=${ATTEMPTS:-3}
delay=${RETRY_SECONDS:-15}

headers=$(curl -fsSI --retry 3 "$url" | tr 'A-Z' 'a-z' | sed 's/\r$//')
version=$(awk -F': ' '/^x-amz-meta-omaha-version: /{print $2}' <<<"$headers")
digest=$(awk -F': ' '/^x-amz-meta-sha256: /{print $2}' <<<"$headers")
if [[ -z $version || ! $digest =~ ^[0-9a-f]{64}$ ]]; then
    echo "missing ego-lite CDN metadata" >&2
    exit 1
fi

hash=$(nix hash convert --hash-algo sha256 --to sri "$digest")
pinned_version="$version+${digest:0:12}"

for ((attempt = 1; attempt <= attempts; attempt++)); do
    if nix store prefetch-file --expected-hash "$hash" --name "$name" "$url" >/dev/null 2>&1; then
        verified=1
        break
    fi
    echo "CDN metadata advertises $digest but does not serve it yet (attempt $attempt/$attempts)" >&2
    (( attempt < attempts )) && sleep $((delay * attempt))
done
if [[ -z ${verified:-} ]]; then
    echo "ego-lite CDN is mid-propagation; leaving pin.nix unchanged" >&2
    exit 1
fi

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
cat >"$tmp" <<EOF
# Maintained by scripts/update.sh; do not edit by hand.
{
  version = "$pinned_version";
  url = "$url";
  hash = "$hash";
}
EOF
if cmp -s "$tmp" "$pin_file"; then
    echo "pin is current: $pinned_version $hash"
    exit 0
fi
mv "$tmp" "$pin_file"
trap - EXIT
echo "pin updated: $pinned_version $hash"
