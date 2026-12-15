cat > ~/ct_setup.sh << 'EOF'
#!/bin/bash
# 128 上：让流量过 conntrack（假网段方案）+ 压小 conntrack 表
set -e
GW_IP=${1:-192.168.164.129}          # 129 的真实地址，充当网关
FAKE_IP=${FAKE_IP:-10.99.99.9}       # 129 lo 上的假地址，必须 /32
SRC_IP=${SRC_IP:-10.99.99.1}         # 128 dummy0 上的源地址，必须 /32
GW_IP=${GW_IP:-192.168.164.129}      # 129 的真实地址
PORT=${PORT:-8000}

# 网卡自动探测，别写死 eth0（Ubuntu 新版本常见 ens33/enp0s3，写死会静默失效）
IFACE=$(ip route get "$GW_IP" | awk '{print $5; exit}')
echo "== 出口网卡: $IFACE =="

echo "== ① dummy0 + /32 源地址 =="
modprobe dummy 2>/dev/null
ip link add dummy0 type dummy 2>/dev/null      # 已存在会报 File exists，忽略
ip addr add "$SRC_IP/32" dev dummy0 2>/dev/null
ip link set dummy0 up

echo "== ② 路由：去假地址走"转发"路径，必经 POSTROUTING =="
ip route replace "$FAKE_IP/32" via "$GW_IP" dev "$IFACE"

echo "== ③ POSTROUTING SNAT（⚠️ OUTPUT 链做不了，内核禁止）=="
iptables -t nat -C POSTROUTING -o "$IFACE" -j SNAT --to-source "$SRC_IP" 2>/dev/null \
  || iptables -t nat -A POSTROUTING -o "$IFACE" -j SNAT --to-source "$SRC_IP"
sysctl -w net.ipv4.ip_forward=1

echo "== ④ 前置验证：流量是否真过 conntrack =="
curl -s -m 5 -o /dev/null "http://${FAKE_IP}:${PORT}/" || true
if conntrack -L 2>/dev/null | grep -q "$FAKE_IP"; then
  echo "OK：表里已看到 $FAKE_IP，实验前提成立"
else
  echo "FAIL：表里没有 $FAKE_IP。按顺序查："
  echo "  1) ip route get $FAKE_IP       → 必须带 via $GW_IP；出现 dev dummy0 说明用了 /24"
  echo "  2) iptables -t nat -L POSTROUTING -n -v → pkts 必须是 0 以外；是 0 说明 -o 网卡名不对"
  echo "  3) （129 上）ip route get $SRC_IP → 必须带 via 192.168.164.128，不能是 local dev lo"
  echo "  4) （129 上）ss -lntp | grep $FAKE_IP → 必须 LISTEN"
  echo "  5) dmesg | tail -3             → 若报 SNAT/MASQUERADE only usable from ... 说明链用错了"
  exit 1
fi

echo "== ⑤ 压小上限 =="
sysctl -w net.netfilter.nf_conntrack_max=128
# buckets 在新版内核只读，改不动不影响本实验（只关系查找性能）
sysctl -w net.netfilter.nf_conntrack_buckets=64 2>/dev/null || true
sysctl net.netfilter.nf_conntrack_count net.netfilter.nf_conntrack_max
chmod +x ~/ct_setup.sh
sudo bash ~/ct_setup.sh 192.168.164.129