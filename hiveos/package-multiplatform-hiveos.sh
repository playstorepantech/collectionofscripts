#!/usr/bin/env bash
set -euo pipefail

base_package=${1:?Usage: package-multiplatform-hiveos.sh upstream-hiveos.tar.gz version rx580-sidecar [outdir]}
version=${2:?}
sidecar=${3:?}
root=$(cd "$(dirname "$0")/.." && pwd)
out=$(mkdir -p "${4:-$root/dist}" && cd "${4:-$root/dist}" && pwd)
hive_version=${version//-/.}

[[ -r $base_package && -x $sidecar ]] || { echo "Base package or RX 580 sidecar is missing" >&2; exit 1; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
tar -C "$tmp" -xzf "$base_package"
pkg="$tmp/iniaku_miner"
[[ -d $pkg ]] || { echo "Expected iniaku_miner/ in upstream HiveOS package" >&2; exit 1; }

install -m 0755 "$root/hiveos/iniaku-multiplatform-h-run.sh" "$pkg/h-run.sh"
install -m 0755 "$root/hiveos/iniaku-multiplatform-h-stats.sh" "$pkg/h-stats.sh"
install -D -m 0755 "$sidecar" "$pkg/rx580/iniaku-miner"
sed -i "s/^CUSTOM_VERSION=.*/CUSTOM_VERSION=$hive_version/" "$pkg/h-manifest.conf"
cp "$root/hiveos/README-iniaku-multiplatform.txt" "$pkg/MULTIPLATFORM.txt"

archive="$out/iniaku_miner-$hive_version.tar.gz"
tar -C "$tmp" --owner=0 --group=0 -czf "$archive" iniaku_miner
(cd "$out" && sha256sum "$(basename "$archive")" > "$(basename "$archive").sha256")
echo "$archive"
