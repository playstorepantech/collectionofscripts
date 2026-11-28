#!/usr/bin/env bash
tmux -L hiveview kill-server 2>/dev/null || true
tmux -L hiveview new-session -d -s hiveview -n main
tmux -L hiveview bind-key -T root C-a kill-session
TOP_CMD=$(cat <<'WATCH'
watch -t -c -n 0.5 'log=/var/log/miner/iniaku_miner/iniaku_miner.log; now=$(date +%s); year=$(date +%Y); month=$(date +%b); monthnum=$(date -d "$month 1" +%-m); day=$(date +%-d); avg=$(tail -n 2000 "$log" 2>/dev/null | awk -v now="$now" -v year="$year" -v month="$monthnum" -v day="$day" "\$6 == \"Mining:\" && \$7 == \"ProgPow\" && \$8 == \"at\" { split(\$4,t,\".\"); split(t[1],h,\":\"); ts=mktime(sprintf(\"%d %d %d %d %d %d\",year,month,day,h[1],h[2],h[3])); if (now-ts >= 0 && now-ts <= 30) {sum+=\$9; n++} } END {if(n) printf \"%.2f\", sum/n/1000000; else printf \"0.00\" }"); progshares=$(grep -F "[iniaku] summary:" "$log" 2>/dev/null | tail -n 1 | sed -nE "s/.*GPU ProgPoW [^ ]+ [^ ]+ \\(([0-9]+\\/[0-9]+) shares\\).*/\\1/p"); [ -n "$progshares" ] || progshares="0/0"; qline=$(grep -E "quantus_iniaku.*speed 10s/60s" "$log" 2>/dev/null | tail -n 1); qrate=$(printf "%s\\n" "$qline" | sed -nE "s/.*speed 10s\\/60s [^ ]+ [^ ]+ ([^ ]+ [^ ]+).*/\\1/p"); qtime=$(printf "%s\\n" "$qline" | sed -nE "s/.*\\[([^]]+Z) INFO.*/\\1/p"); qepoch=$(date -d "$qtime" +%s 2>/dev/null); [ -n "$qepoch" ] || qepoch="$now"; age=$((now-qepoch)); [ "$age" -ge 0 ] || age=0; mins=$((age/60)); secs=$((age%60)); qage="last ${mins} min ${secs} sec"; [ "$mins" -eq 0 ] && qage="last ${secs} sec"; qcounts=$(grep -E "quantus_iniaku.*accepted \\(" "$log" 2>/dev/null | tail -n 1 | sed -nE "s/.*accepted \\(([0-9]+)\\/([0-9]+)\\).*/\\1 \\2/p"); [ -n "$qcounts" ] || qcounts="0 0"; qa=${qcounts% *}; qr=${qcounts#* }; qt=$((qa+qr)); [ -n "$qrate" ] || qrate="0.00 MH/s"; shareline=$(printf "ProgPoW %s %s MH/s last 30 sec | Quantus %s/%s %s %s" "$progshares" "$avg" "$qa" "$qt" "$qrate" "$qage"); motd | awk -v share="$shareline" "BEGIN{shown=0} !shown && /[0-9a-fA-F][0-9a-fA-F]:[0-9a-fA-F][0-9a-fA-F].[0-9]/ {print share; shown=1} {print} END{if(!shown) print share}" | awk "/=== Commands FAQ ===/{exit} {print}"'
WATCH
)
tmux -L hiveview send-keys -t hiveview:main.0 "$TOP_CMD" C-m
tmux -L hiveview split-window -v -p 65 -t hiveview:main
tmux -L hiveview send-keys -t hiveview:main.1 "echo ''; tail -F /var/log/miner/*/*.log 2>/dev/null || miner" C-m
tmux -L hiveview select-pane -t hiveview:main.1
exec tmux -L hiveview attach-session -t hiveview
