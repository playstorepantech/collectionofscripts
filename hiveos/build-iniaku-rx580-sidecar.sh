#!/usr/bin/env bash
set -euo pipefail

source_dir=${1:?Usage: build-iniaku-rx580-sidecar.sh /path/to/iniaku-miner-v1.0.18-beta}
miner_dir=/hive/miners/custom/iniaku_miner
[[ -f "$source_dir/Cargo.toml" && -f "$source_dir/src/main.rs" ]] || { echo "IniAku source tree not found: $source_dir" >&2; exit 1; }
version=$(sed -nE 's/^version = "([^"]+)"/\1/p' "$source_dir/Cargo.toml" | head -n1)
[[ $version == 1.0.18 ]] || { echo "Expected IniAku miner 1.0.18 source; found $version" >&2; exit 1; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
tar --exclude=.git -C "$source_dir" -cf - . | tar -C "$tmp" -xf -

# Each scheduler controls its Quantus fallback over localhost; give the RX 580 scheduler its own port.
sed -i 's/const GPU2_API_PORT: u16 = 60062;/const GPU2_API_PORT: u16 = 60063;/' "$tmp/src/main.rs"
grep -q 'const GPU2_API_PORT: u16 = 60063;' "$tmp/src/main.rs"
# Cargo 1.75 on HiveOS cannot read lockfile v4; v3 retains the same locked dependency versions.
sed -i 's/^version = 4$/version = 3/' "$tmp/Cargo.lock"
cargo build --release --locked --manifest-path "$tmp/Cargo.toml"
install -D -m 0755 "$tmp/target/release/iniaku-miner" "$miner_dir/rx580/iniaku-miner"
