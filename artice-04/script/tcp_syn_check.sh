#!/usr/bin/env bash
echo "===== 1. 半连接溢出统计 ====="
netstat -s 2>/dev/null | grep -i "SYNs to LISTEN" || echo "无统计(需要root权限)"

echo -e "\n===== 2. 当前SYN_RECV连接数量 ====="
ss -ant state syn-recv | wc -l
ss -ant state syn-recv | head -5

echo -e "\n===== 3. Listen端口队列状态(Recv-Q/Send-Q) ====="
ss -lnt | head -10

echo -e "\n===== 4. 内核关键参数 ====="
sysctl net.ipv4.tcp_max_syn_backlog net.ipv4.tcp_syncookies net.core.somaxconn

echo -e "\n===== 5. iptables INPUT链端口匹配规则 ====="
sudo iptables -L INPUT -n -v 2>/dev/null | grep -E "dpt:8000|DROP" | head -10

echo -e "\n===== 6. 网卡收发错误统计 ====="
ip -s link show | grep -A 2 "ens33" | head -3

echo -e "\n===== 排障完成，请结合Wireshark抓包综合分析 ====="