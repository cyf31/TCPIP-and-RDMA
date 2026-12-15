#!/bin/bash
# 用法: ./set_netem.sh <单程延迟ms> <丢包率%> <限速>
# 例:   ./set_netem.sh 20 0 100mbit
DEV=$(ip route | awk '/default/{print $5; exit}')
D=${1:-0}; L=${2:-0}; R=${3:-100mbit}

sudo tc qdisc del dev $DEV root 2>/dev/null

if [ "$D" = "0" ] && [ "$L" = "0" ]; then
  sudo tc qdisc add dev $DEV root handle 1: tbf rate $R burst 32kb limit 100kb
else
  sudo tc qdisc add dev $DEV root handle 1: netem delay ${D}ms loss ${L}% limit 10000
  sudo tc qdisc add dev $DEV parent 1:1 handle 10: tbf rate $R burst 32kb limit 100kb
fi

echo "[+] $DEV: delay=${D}ms loss=${L}% rate=$R"
tc qdisc show dev $DEV
