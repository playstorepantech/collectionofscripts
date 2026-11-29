# HiveOS Miner Viewer and GPU Stats Watchdog

This repository contains `hive.sh`, a terminal viewer for a HiveOS mining rig, plus an optional GPU stats watchdog service. The viewer does not change mining configuration. Its lower pane can run HiveOS's `miner` command as a fallback if the log tail command fails. The watchdog is a separate service that can reboot a rig when GPU telemetry disappears; install it only if that behavior is wanted.

## HiveOS miner viewer (`hive.sh`)

`hive.sh` opens a two-pane tmux dashboard for HiveOS rigs using the custom `iniaku_miner` log format.

- The upper pane redraws the HiveOS `motd` display every 500 ms. It inserts share statistics immediately above the GPU device list and hides the commands FAQ section.
- The lower pane follows miner logs under `/var/log/miner/*/*.log` so new log output remains visible as files rotate.
- Pressing **Ctrl+A** exits the entire viewer session and closes both panes. It does not leave the viewer running in the background.

The share line contains:

- **ProgPoW:** the latest accepted/total count from the miner's summary record, plus the mean of ProgPoW hash-rate log entries from the previous 30 seconds.
- **Quantus:** accepted/total derived from the latest `accepted (accepted/rejected)` record, plus the miner's 60-second rate and the age of its latest rate record.

The display refreshes every 500 ms, but share counts and rates update when the miner writes new log records. Missing values display as zero until matching log records appear. A narrow terminal may wrap the share line; a terminal around 100 columns wide or more is recommended.

### Requirements

- HiveOS with Bash and a usable terminal (TTY).
- `tmux` with support for the `-L` socket option, plus `watch`, `motd`, `tail`, `grep`, `sed`, `awk`, and GNU `date`.
- A running `iniaku_miner` instance writing `/var/log/miner/iniaku_miner/iniaku_miner.log` with ProgPoW summary/mining records and Quantus `speed 10s/60s` and `accepted` records.
- Read access to the miner log files. Run as root if the rig's log permissions require it.

The viewer was developed against HiveOS Ubuntu 22.04, tmux 3.2a, and the `iniaku_miner` log format. Other miners or log formats may require adjusting the hard-coded log path and parsing expressions in `hive.sh`.

### IniAku mixed-GPU ProgPoW note

On a rig with five Vega GPUs and two RX 5700 XTs, IniAku miner 1.0.4 left both RX 5700 XTs idle during ProgPoW even though all seven devices were selected. Updating to IniAku 1.0.18-beta resolved the observed issue: both RX 5700 XTs loaded and the combined ProgPoW rate reached 129–133 MH/s. The root cause and test evidence are recorded in [RESUME_INIAKU_GPU.md](RESUME_INIAKU_GPU.md). The package download is on the [official IniAku miners page](https://epic.iniaku.my.id/miners).

### Install and launch

From a clone of this repository on the rig, run:

```bash
sudo install -m 0755 hive.sh /home/user/hive.sh
/home/user/hive.sh
```

Alternatively, run `./hive.sh` directly from the repository directory. To launch it with the short command `hive`, create a command link in a directory that appears before HiveOS's `/hive/bin` in `PATH`:

```bash
sudo install -d /root/.local/bin
sudo ln -sf /home/user/hive.sh /root/.local/bin/hive
```

For interactive Bash shells, an alias also works:

```bash
echo 'alias hive=/home/user/hive.sh' >> ~/.bashrc
source ~/.bashrc
```

HiveOS supplies its own command named `hive`; if it takes precedence, use the full script path or ensure the alias or link is active in the current shell.

### Parameters and flags

There are no command-line parameters, environment flags, or configuration file. The miner log path is currently fixed at `/var/log/miner/iniaku_miner/iniaku_miner.log` in `hive.sh`.

### Controls and behavior

- **Ctrl+A:** close the complete viewer session. The script uses a separate tmux socket named `hiveview`, so its key binding does not change the default tmux server's bindings.
- Starting `hive.sh` again stops the previous viewer server on that same `hiveview` socket before creating a fresh one.
- The lower pane runs `tail -F /var/log/miner/*/*.log`. If that command fails (for example, when no matching log files exist), the script falls back to running HiveOS's `miner` command.
- The viewer does not configure pools, overclocks, or miner settings. It does not install a service or start in the background.

## HiveOS GPU Stats Watchdog

This repository contains an installer and a rollback script for a HiveOS service that reboots a mining rig when GPU telemetry disappears during mining.

## What it monitors

The service waits 60 seconds after it starts, then checks every 10 seconds. It only acts while HiveOS indicates mining is active and the Hive miner process is running. It checks `/run/hive/gpu-stats.json` against the AMD GPU list in `/run/hive/gpu-detect.json`. Stats are considered unhealthy if the stats file is missing or more than 60 seconds old, if AMD GPU entries are missing, or if an AMD GPU temperature or power reading is invalid.

If stats remain unhealthy for 30 seconds, the service writes a persistent reboot marker and reboots once. The marker prevents another reboot for the same incident. It is cleared only after stats remain healthy for five minutes.

## Install

Run this on the HiveOS rig as root:

```bash
curl -fsSL https://raw.githubusercontent.com/playstorepantech/collectionofscripts/main/install-hive-gpu-stats-watchdog.sh | sudo bash
```

The installer saves a checkpoint under `/hive-config/checkpoints/`, installs and enables `hive-gpu-stats-watchdog.service`, and starts it.

## Roll back / disable

Run this on the rig as root:

```bash
curl -fsSL https://raw.githubusercontent.com/playstorepantech/collectionofscripts/main/rollback-hive-gpu-stats-watchdog.sh | sudo bash
```

This creates `/hive-config/disable-gpu-stats-watchdog`, then stops and disables the service. The disable flag remains in place so a later service start will not re-enable reboot behavior. To install again intentionally, remove that flag first, then rerun the installer.

## Check status and logs

```bash
systemctl status hive-gpu-stats-watchdog.service
journalctl -u hive-gpu-stats-watchdog.service -f
journalctl -t hive-gpu-stats-watchdog -n 50
```

The service script and rollback helper are installed in `/hive-config/`. Checkpoints from installation are kept in `/hive-config/checkpoints/`.
