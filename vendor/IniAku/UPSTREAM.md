# Vendored upstream source

`iniaku-miner/` is the IniAku upstream source at tag `v1.0.18-beta`, commit `710a96cde528e26e9128ee2506f03d5e64e552c1`.

The upstream source retains the original Quantus API port 60062 and GPL-3.0 license. The package builder compiles this pinned source as the primary platform-0 launcher, then builds a separate copy with API port 60063 for the platform-1 RX 580 sidecar.

The vendored source has Git-style LF line endings; the upstream packaging script restores Windows CRLF for `start.cmd` in Windows archives.
