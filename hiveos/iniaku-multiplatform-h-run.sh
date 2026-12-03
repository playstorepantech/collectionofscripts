#!/usr/bin/env bash
cd "$(dirname "$0")" || exit 1
. h-manifest.conf

# lan= from the flight sheet: pin the region hostname to the LAN IP (and drop an old pin).
read -r lan_ip lan_host < .lan_host 2>/dev/null
sed -i '/# iniaku-lan-'"$CUSTOM_NAME"'$/d' /etc/hosts 2>/dev/null
[[ -n $lan_ip ]] && echo "$lan_ip $lan_host # iniaku-lan-$CUSTOM_NAME" >> /etc/hosts

# Quantus on AMD/Intel runs on Vulkan; HiveOS AMD images ship OpenCL only.
if grep -q '"algo": *"\(quantus\|qpow\)"' "$CUSTOM_CONFIG_FILENAME" 2>/dev/null && [[ ! -e /proc/driver/nvidia/version ]] \
	&& ! ls /usr/share/vulkan/icd.d/*.json /etc/vulkan/icd.d/*.json >/dev/null 2>&1; then
	echo "[iniaku] Quantus needs a Vulkan driver on AMD/Intel, none found. Install it once with:"
	echo "[iniaku]   apt update && apt install -y libvulkan1 mesa-vulkan-drivers"
fi
mkdir -p "$(dirname "$CUSTOM_LOG_BASENAME")"

# IniAku/Epic's ProgPoW engine uses one OpenCL platform per process. On this rig, platform 0
# contains the eight Vega/Navi cards and platform 1 contains the RX 580. Run one scheduler per
# platform so each side gets both ProgPoW and the configured fallback pool between Epic turns.
base=$(dirname "$CUSTOM_CONFIG_FILENAME")
runtime_config="$base/iniaku-runtime.json"
rx580_dir="$base/rx580"
rx580_config="$rx580_dir/iniaku-miner.json"

jq '.gpu.devices = "all" | .gpu["opencl-platform"] = 0' \
	"$CUSTOM_CONFIG_FILENAME" > "$runtime_config" || exit 1
jq '.gpu.devices = "all"
    | .gpu["opencl-platform"] = 1
    | .worker += "-rx580"
    | if .gpu.fallback then .gpu.fallback.user += "-rx580" else . end' \
	"$CUSTOM_CONFIG_FILENAME" > "$rx580_config" || exit 1

mkdir -p "$rx580_dir/gpu" "$rx580_dir/gpu2"
ln -sfn "$base/gpu/epic-miner" "$rx580_dir/gpu/epic-miner"
ln -sfn "$base/gpu/quantus-iniaku" "$rx580_dir/gpu/quantus-iniaku"
ln -sfn "$base/gpu/libppow.so" "$rx580_dir/gpu/libppow.so"
ln -sfn "$base/gpu/plugins" "$rx580_dir/gpu/plugins"

instances=()
stop_instances() {
	trap - INT TERM
	for pid in "${instances[@]}"; do kill -INT "$pid" 2>/dev/null || true; done
	for pid in "${instances[@]}"; do wait "$pid" 2>/dev/null || true; done
}
trap stop_instances INT TERM

./iniaku-miner -c "$runtime_config" > >(tee --append "$CUSTOM_LOG_BASENAME.log") 2>&1 &
instances+=("$!")
"$rx580_dir/iniaku-miner" -c "$rx580_config" > >(tee --append "$CUSTOM_LOG_BASENAME-rx580.log") 2>&1 &
instances+=("$!")

status=0
wait -n "${instances[@]}" || status=$?
stop_instances
exit "$status"
