cat > "$HOME/program/run_lab.sh" <<'EOF'
#!/bin/bash
SRV=192.168.164.129
HERE="$(cd "$(dirname "$0")" && pwd)"

command -v iperf3 >/dev/null || { echo "!! 没装 iperf3: sudo apt install -y iperf3"; exit 1; }
sudo modprobe tcp_bbr 2>/dev/null
sysctl net.ipv4.tcp_available_congestion_control | grep -q bbr \
    || { echo "!! 本机不支持 bbr"; exit 1; }

# 先确认服务端活着
iperf3 -c $SRV -t 2 >/dev/null 2>&1 || { echo "!! 连不上 $SRV 的 iperf3 服务端"; exit 1; }

for ITEM in "$@"; do
  D=${ITEM%%:*}; L=${ITEM##*:}; [ "$L" = "$D" ] && L=0
  TAG="d${D}_l${L}"
  echo "########## 单程${D}ms 丢包${L}% ##########"
  sudo "$HERE/set_netem.sh" "$D" "$L" 100mbit
  ping -c 3 -q $SRV | grep rtt

  for C in cubic bbr; do
    F="$HERE/r_${TAG}_${C}.json"
    iperf3 -c $SRV -t 30 -C $C --json > "$F" 2>"$HERE/err_${TAG}_${C}.txt"
    if [ ! -s "$F" ]; then
      echo "$C -> !! 失败, 见 err_${TAG}_${C}.txt: $(cat "$HERE/err_${TAG}_${C}.txt")"
      continue
    fi
    SENT=$(python3 -c "import json;print(json.load(open('$F'))['end']['sum_sent']['bits_per_second']/1e6)" 2>/dev/null)
    RECV=$(python3 -c "import json;print(json.load(open('$F'))['end']['sum_received']['bits_per_second']/1e6)" 2>/dev/null)
    LOST=$(python3 -c "import json;d=json.load(open('$F'))['end']['sum_sent'];print(d.get('lost_packets','?'))" 2>/dev/null)
    echo "$C -> 发送 ${SENT} Mbit/s | 接收 ${RECV} Mbit/s | 丢包 $LOST"
  done
done

sudo tc qdisc del dev $(ip route | awk '/default/{print $5;exit}') root 2>/dev/null
echo "== 完成, 网损已清 =="
EOF
chmod +x "$HOME/program/run_lab.sh"
