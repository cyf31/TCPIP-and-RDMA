#!/usr/bin/env bashecho "===== TCP整体状态汇总 ====="
ss -s
echo "===== 各状态连接数量 ====="
ss -ant | awk 'NR>1 {++s[$1]} END {for(k in s) printf "  %-12s: %d\n", k, s[k]}'
echo "===== TIME_WAIT数量 ====="
ss -ant state time-wait | wc -l
echo "===== TIME_WAIT按目标IP:端口统计 ====="
ss -ant state time-wait | awk '{print $4,$5}' | sort | uniq -c | sort -nr | head -10
echo "===== 本地端口范围 ====="cat /proc/sys/net/ipv4/ip_local_port_range
echo "===== tcp_tw_reuse当前值 ====="
sysctl net.ipv4.tcp_tw_reuse
echo "===== tcp_max_tw_buckets ====="cat /proc/sys/net/ipv4/tcp_max_tw_buckets