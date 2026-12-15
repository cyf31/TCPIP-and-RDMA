#!/usr/bin/env bash
echo "====== 1. 内核与可用算法 ======"
uname -r
sysctl net.ipv4.tcp_available_congestion_control
sysctl net.ipv4.tcp_congestion_control
 
echo -e "\n===== 2. BBR 模块状态 ======"
lsmod | grep tcp_bbr || echo "tcp_bbr 未加载"
ls /lib/modules/$(uname -r)/kernel/net/ipv4/tcp_bbr.ko 2>/dev/null || echo "未找到模块文件"
 
echo -e "\n===== 3. 默认 qdisc（BBR 需要 fq）====="
sysctl net.core.default_qdisc
DEV=$(ip route | awk '/default/{print $5; exit}')
echo "默认网卡: $DEV"
tc qdisc show dev "$DEV"
 
echo -e "\n===== 4. netem 注入状态 ======"
tc -s qdisc show dev "$DEV" | head -10
 
echo -e "\n===== 5. 当前连接的拥塞状态 ======"
ss -tin | grep -E "cubic|bbr:|rtt:" | head -10
 
echo -e "\n===== 6. 重传与丢包统计 ======"
nstat -s 2>/dev/null | grep -iE "segments retrans|retransmits|lost" | head -5
 
echo -e "\n===== 排障完成，请结合 iperf3 数据与 Wireshark 综合分析 ======"