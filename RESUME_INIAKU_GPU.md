# IniAku GPU troubleshooting — current project summary

## Project and original problem

This rig has five Vega GPUs and two RX 5700 XTs. With no `devices=` flight-sheet option, all seven AMD OpenCL devices should be used by the IniAku miner for Epic ProgPoW and by Quantus during fallback turns.

The original installed package, IniAku miner 1.0.4, reported about 90 MH/s on ProgPoW while both RX 5700 XTs (OpenCL indexes 4 and 6; PCI buses `10:00.0` and `16:00.0`) sat at 0% load. The five Vega GPUs were active. This fell short of the expected ~120 MH/s.

## Root cause

The evidence points to a limitation or bug in IniAku miner 1.0.4's ProgPoW handling of this mixed Vega/Navi GPU list. Hive selected all seven devices, and the RX 5700 XTs were healthy: each worked alone or as the `[4,6]` pair, and Quantus could use them. The old dual-miner nevertheless dispatched ProgPoW only to the five Vegas. The exact internal failure in the 1.0.4 binary is not exposed in its logs, so the specific faulty code path (for example, device indexing versus engine initialization) was not proven.

Updating to IniAku 1.0.18-beta resolved the observed behavior: its GPU discovery and ProgPoW self-tests covered all seven devices, including both `gfx1010` cards, and ProgPoW rose above 120 MH/s with both Navi cards loaded. This identifies the old miner version's mixed-device ProgPoW handling as the root cause at the level supported by the evidence.

## Correction made

Updated `/hive/miners/custom/iniaku_miner` to the official IniAku HiveOS package **1.0.18-beta**. Its built-in GPU discovery and newer IniAku engines handle the full mixed-device list without the old wrapper's ordinal masking/remapping. The flight-sheet configuration was preserved; Hive regenerated the no-device-flag selection as `"0,1,2,3,4,5,6"`.

The downloaded official package is saved at `/home/user/iniaku_miner-1.0.18.beta.tar.gz` (SHA-256 `391d6722a76963b0467dc34419086a25c226e3146589dab057a8da65f646f6ef`). The official HiveOS package is available at <https://epic.iniaku.my.id/storage/hiveos/iniaku_miner-1.0.18.beta.tar.gz>. The existing 1.0.4/1.0.5 archives were left unchanged. The new release also enables Cuckoo mining by default; the current generated config has `gpu.cuckoo: true`.

## Verification

- The official 1.0.18-beta package was first run from a staging directory through its IniAku dual-miner launcher on all seven devices. ProgPoW reached **123.8 MH/s** with 8 accepted and 0 rejected shares.
- The installed package was then tested through Hive's normal `miner start` launcher. It reported **129–133 MH/s** during ProgPoW; the summary recorded **8/8 accepted shares and 0 rejected**.
- During that installed ProgPoW turn, both RX 5700 XTs were at **99% load**, with about **102 W** on OpenCL GPU 4 and **105 W** on GPU 6. The log reported ProgPoW self-tests passing on every device.
- During the fallback turn, the newer Quantus engine enumerated and assigned workers to all seven OpenCL devices, including indexes 4 and 6.
- After verification, I stopped the miner with `/hive/bin/miner stop`. `screen -ls miner` showed no miner session, and no IniAku, Epic, or Quantus processes remained.

## Current state and next steps

- Installed miner package: **1.0.18-beta**.
- Flight-sheet device selection: no `devices=` argument; regenerated config selects all seven devices.
- Current wallet, worker, and Quantus fallback configuration were preserved.
- The project repository contains the troubleshooting summary and package reference; the 86 MB HiveOS package archive remains a separate local artifact and is not stored in Git.
- The requested fix and post-install test are complete. If this troubleshooting resumes, first check the active miner state and read this summary before making changes.

## Update practice

Whenever this task is resumed or another change is made, keep this note current with: the project goal, the problem observed, each correction, test results, and whether a mining process is left running.

## RX 580 multi-platform fix — 2026-12-03

- The RX 580 is PCI `14:00.0` and appears as `Ellesmere` on OpenCL platform 1. Platform 0 contains the other eight Vega/Navi cards (`gfx900`/`gfx1010`). Epic ProgPoW selects one OpenCL platform per process, which is why the original single instance omitted the RX 580. `devices=all` alone does not combine platforms.
- Updated the installed HiveOS `h-run.sh` to launch two IniAku 1.0.18 schedulers from the same flight-sheet settings: platform 0 with all eight Vega/Navi cards, and a platform 1 sidecar for the RX 580. Both schedulers run the Epic ProgPoW engine and the configured Quantus fallback, switching Quantus off during ProgPoW turns. The RX 580 worker has a `-rx580` suffix, and its scheduler uses API port 60063 so the two Quantus controllers do not conflict. `h-stats.sh` combines the two stats files into nine HiveOS GPU rows.
- The RX 580 sidecar binary is built from the upstream IniAku 1.0.18 source with its Quantus API port changed from 60062 to 60063. Rebuild instructions and the installed wrapper scripts are tracked under `hiveos/` in this repository.
- Verification on the original flight sheet: platform 0 discovered eight GPUs, all eight ProgPoW self-tests passed, and it reached about **122–126 MH/s** with accepted Epic shares. Platform 1 identified `[0] Ellesmere`, passed the RX 580 ProgPoW self-test at about **9.36 MH/s**, and received **4/4 accepted Epic shares** in the test run.
- Quantus initialized on all eight platform 0 GPUs and accepted a share. The RX 580 Quantus engine initialized on `Ellesmere`, assigned its worker, received pool jobs, hashed at up to about **21 MH/s**, resumed during non-ProgPoW turns, and paused during ProgPoW turns. No accepted Quantus share from the RX 580 was observed during this short verification window.
- Tested `/hive/bin/miner stop`: both scheduler processes and all Epic/Quantus children exited. Restarted the original flight sheet after testing; it is currently running both platform schedulers. The local wrapper edits may need reinstalling after a custom miner package update.

## RX 580 follow-up — 2026-12-03

- The rig has nine AMD cards; the RX 580 is PCI `14:00.0` (Hive GPU 6). IniAku 1.0.18-beta's original `devices=0,1,2,3,4,5,6,7,8` selection exposed only OpenCL devices 0–7 to ProgPoW, so it skipped device 8. A previous `devices=all` attempt wedged in `drm_open` with a blocked DMA fence; reboot cleared the uninterruptible miner process.
- After reboot, OpenCL enumeration found two AMD platforms. Platform 0 exposes eight Vega/Navi devices (`gfx900`/`gfx1010`); platform 1 exposes one `Ellesmere` device, the RX 580. This explains why the default platform did not include Polaris.
- With the original flight sheet stopped, a temporary test config selected `opencl-platform: 1` and `devices: all`. IniAku found one GPU, Epic-Miner reported `OpenCL platform 1 ... [0] Ellesmere`, and RX 580 passed the ProgPoW period self-test at about **9.36 MH/s**. The test was brief; no accepted share was observed.
- The test was stopped and the original flight sheet was restarted. It is running with the original platform 0 setup; ProgPoW still uses only devices 0–7, so the RX 580 is **not yet included in regular ProgPoW mining**. Selecting platform 1 for the whole existing flight sheet would limit that instance to the RX 580. A configuration that runs all nine cards together (likely separate platform-specific mining instances) remains unresolved.
