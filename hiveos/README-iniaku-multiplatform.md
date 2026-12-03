# IniAku multi-platform HiveOS setup

This rig has eight Vega/Navi GPUs on AMD OpenCL platform 0 and an RX 580 (`Ellesmere`, PCI `14:00.0`) on platform 1. The Epic ProgPoW engine selects one OpenCL platform per process, so the HiveOS wrapper runs two IniAku schedulers. Each scheduler runs ProgPoW on its platform and its own Quantus fallback between Epic turns.

The RX 580 scheduler uses Quantus API port 60063; the main scheduler keeps port 60062. Its worker names have the `-rx580` suffix. `h-run.sh` creates runtime configs from the flight sheet and links the installed GPU engines into the RX 580 sidecar directory. `h-stats.sh` combines both stats files so HiveOS shows nine GPU entries.

## Install

Stop the miner before installing or changing the running wrapper. Build the sidecar from the matching upstream IniAku source tag:

```sh
sudo apt-get update && sudo apt-get install -y cargo rustc
git clone --depth 1 --branch v1.0.18-beta https://github.com/IniAku/iniaku-miner.git /tmp/iniaku-miner18
sudo ./hiveos/build-iniaku-rx580-sidecar.sh /tmp/iniaku-miner18
```

Install the wrappers, then start the existing flight sheet:

```sh
sudo cp hiveos/iniaku-multiplatform-h-run.sh /hive/miners/custom/iniaku_miner/h-run.sh
sudo cp hiveos/iniaku-multiplatform-h-stats.sh /hive/miners/custom/iniaku_miner/h-stats.sh
sudo chmod 755 /hive/miners/custom/iniaku_miner/h-run.sh /hive/miners/custom/iniaku_miner/h-stats.sh
sudo /hive/bin/miner start
```

The RX 580 sidecar binary is built with Quantus control port 60063 so it can run alongside the primary scheduler. The wrapper stops both schedulers when HiveOS stops the miner. A custom miner package reinstall can replace these local wrapper changes; reinstall the tracked wrappers afterward.
