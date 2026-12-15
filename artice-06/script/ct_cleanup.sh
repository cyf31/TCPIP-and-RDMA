cat > ~/ct_cleanup.sh << 'EOF'
#!/bin/bash
# 128 上：把实验改动全部还原（129 上的清理见脚本末尾提示）
set +e
FAKE_IP=${FAKE_IP:-10.99.99.9}
SRC_IP=${SRC_IP:-10.99.99.1}
GW_IP=${GW_IP:-192.168.164.129}
IFACE=$(ip route get "$GW_IP" 2>/dev/null | awk '{print $5; exit}')

echo "== ① 恢复 max（按内存自动值，或你原来的值）=="
sysctl -w net.netfilter.nf_conntrack_max=${RESTORE_MAX:-262144}

echo "== ② 删除 POSTROUTING SNAT 规则 =="
iptables -t nat -D POSTROUTING -o "$IFACE" -j SNAT --to-source "$SRC_IP" 2>/dev/null \
  && echo "已删除" || echo "没找到规则（可能已删过）"
iptables -t nat -L POSTROUTING -n -v

echo "== ③ 拆假网段路由与 dummy0 =="
ip route del "$FAKE_IP/32" via "$GW_IP" dev "$IFACE" 2>/dev/null
ip addr del "$SRC_IP/32" dev dummy0 2>/dev/null
ip link del dummy0 2>/dev/null && echo "dummy0 已删" || echo "dummy0 已不存在"

echo "== ④ 清理 8.7 加的别名 IP =="
for i in 2 3 4 5; do
  ip addr del 192.168.164.20$i/24 dev "$IFACE" 2>/dev/null
done

echo "== ⑤ 清表 =="
conntrack -F 2>/dev/null || echo "清表跳过"
sysctl net.netfilter.nf_conntrack_count net.netfilter.nf_conntrack_max

echo
echo "== ⑥ 下面这些要在 129 上手动执行 =="
echo "  sudo ip addr del ${FAKE_IP}/32 dev lo"
echo "  sudo ip route del ${SRC_IP}/32 via 192.168.164.128 dev ${IFACE}"
echo "  sudo iptables -D INPUT -d 224.0.0.5 -j DROP   # 若 8.4 加过"
EOF
chmod +x ~/ct_cleanup.sh
sudo bash ~/ct_cleanup.sh