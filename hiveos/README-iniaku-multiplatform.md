# IniAku multi-platform HiveOS package

This rig has eight Vega/Navi GPUs on AMD OpenCL platform 0 and an RX 580 (`Ellesmere`, PCI `14:00.0`) on platform 1. The Epic ProgPoW engine selects one OpenCL platform per process, so the HiveOS wrapper runs two IniAku schedulers. Each scheduler runs ProgPoW on its platform and its own Quantus fallback between Epic turns.

The RX 580 scheduler uses Quantus API port 60063; the main scheduler keeps port 60062. Its worker names have the `-rx580` suffix. `h-run.sh` creates runtime configs from the flight sheet and links the installed GPU engines into the RX 580 sidecar directory. `h-stats.sh` combines both stats files so HiveOS shows nine GPU entries.

## Install on a fresh HiveOS rig

Use the [multi-platform HiveOS package](https://github.com/playstorepantech/collectionofscripts/releases/download/hiveos-rx580-v1.0.18-rx580.1/iniaku_miner-1.0.18.rx580.1.tar.gz) as the flight sheet's custom miner **Installation URL**. The archive contains the upstream IniAku 1.0.18-beta engines, the main launcher, the RX 580 sidecar, and the HiveOS scripts. No compiler, source checkout, or separate post-install build is needed on the rig.

Keep the existing flight sheet wallet, pool, and fallback settings. Set its custom miner URL to the release asset, then start the flight sheet. The RX 580 worker uses a `-rx580` suffix.

## Rebuild the package

The exact upstream `IniAku/iniaku-miner` source at `v1.0.18-beta` is vendored in `vendor/IniAku/iniaku-miner/`, alongside its GPL-3.0 license. The tracked package builder compiles the primary launcher and RX 580 sidecar, downloads the upstream engine releases pinned in `engines.env`, and assembles the single HiveOS archive. The tested archive is published as a GitHub release asset.

To build locally with Rust/Cargo, curl, unzip, and build tools installed:

```sh
./hiveos/build-hiveos-package.sh 1.0.18-rx580.1
```

To rebuild using an existing upstream HiveOS package as the engine source:

```sh
./hiveos/build-hiveos-package.sh 1.0.18-rx580.1 dist /path/to/iniaku_miner-1.0.18.beta.tar.gz
```
