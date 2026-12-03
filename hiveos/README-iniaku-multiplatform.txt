IniAku 1.0.18 multi-platform HiveOS package

This package includes the original IniAku 1.0.18-beta miner and a bundled RX 580 sidecar. Its
HiveOS launcher starts platform 0 for the eight Vega/Navi GPUs and platform 1 for the RX 580;
both schedulers run ProgPoW and the configured Quantus fallback. The RX 580 worker suffix is
-rx580. HiveOS stats combine both schedulers into nine GPU rows.

The RX 580 scheduler uses localhost Quantus API port 60063; the primary scheduler uses 60062.
The HiveOS stop command stops both schedulers and their engine processes.

This custom package was tested on the rig in the project progress note. A different GPU lineup
may use different OpenCL platform indexes and should be checked before relying on this package.
