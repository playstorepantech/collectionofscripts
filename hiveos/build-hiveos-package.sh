#!/usr/bin/env bash
set -euo pipefail

version=${1:-1.0.18-rx580.1}
out=$(mkdir -p "${2:-$(dirname "$0")/../dist}" && cd "${2:-$(dirname "$0")/../dist}" && pwd)
base_package=${3:-}
root=$(cd "$(dirname "$0")/.." && pwd)
upstream="$root/vendor/IniAku/iniaku-miner"
[[ -f "$upstream/Cargo.toml" ]] || { echo "Pinned upstream source missing: $upstream" >&2; exit 1; }
grep -q 'const GPU2_API_PORT: u16 = 60062;' "$upstream/src/main.rs" || { echo "Vendored primary source must retain upstream API port 60062" >&2; exit 1; }

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

if [[ -z $base_package ]]; then
	# Build the platform-0 launcher from the vendored upstream source.
	mkdir -p "$work/main-source"
	tar --exclude=.git -C "$upstream" -cf - . | tar -C "$work/main-source" -xf -
	# Cargo 1.75 on HiveOS cannot parse lockfile v4; changing only the lockfile format preserves locked versions.
	sed -i 's/^version = 4$/version = 3/' "$work/main-source/Cargo.lock"
	cargo build --release --locked --manifest-path "$work/main-source/Cargo.toml"
	main_launcher="$work/main-source/target/release/iniaku-miner"

	# Reuse the pinned upstream package scripts and engine versions.
	base_version=1.0.18-beta
	"$upstream/package/package.sh" linux "$base_version" "$main_launcher" "$out"
	linux_package="$out/iniaku-miner-$base_version-linux-x64.tar.gz"
	"$upstream/package/package-hiveos.sh" "$linux_package" "$base_version" "$out"
	base_package="$out/iniaku_miner-1.0.18.beta.tar.gz"
fi

sidecar="$work/iniaku-miner-rx580"
"$root/hiveos/build-iniaku-rx580-sidecar.sh" "$upstream" "$sidecar"
"$root/hiveos/package-multiplatform-hiveos.sh" "$base_package" "$version" "$sidecar" "$out"

# Keep only the installable multi-platform HiveOS archive in the release artifact directory.
rm -f "$out/iniaku_miner-1.0.18.beta.tar.gz" "$out/iniaku_miner-1.0.18.beta.tar.gz.sha256"
