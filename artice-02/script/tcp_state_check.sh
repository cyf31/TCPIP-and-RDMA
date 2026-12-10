#!/usr/bin/env bash
# tcp_state_check.sh
# 功能：一键统计服务器TCP各状态连接数量，快速定位CLOSE_WAIT等异常堆积
# 用法：chmod +x tcp_state_check.sh && ./tcp_state_check.sh

echo "========================================="
echo "  TCP连接状态排障工具"
echo "  执行时间：$(date '+%Y-%m-%d %H:%M:%S')"
echo "========================================="

echo ""
echo "===== 1. TCP整体状态汇总（ss -s）====="
ss -s

echo ""
echo "===== 2. 各TCP状态连接数量统计 ====="
ss -ant | awk 'NR>1 {++s[$1]} END {for(k in s) printf "  %-12s : %d\n", k, s[k]}'

echo ""
echo "===== 3. CLOSE_WAIT连接明细 ====="
ss -ant state close-wait

echo ""
echo "===== 4. CLOSE_WAIT按对端IP统计 ====="
ss -ant state close-wait | awk 'NR>1 {print $4}' | cut -d: -f1 | sort | uniq -c | sort -nr | head -10

echo ""
echo "===== 5. 占用CLOSE_WAIT最多的进程 ====="
ss -antp state close-wait | grep -v "127.0.0.1" | awk -F'pid=' '{print $2}' | awk '{print $1}' | sort | uniq -c | sort -nr | head -5

echo ""
echo "===== 6. TIME_WAIT连接数量 ====="
ss -ant state time-wait | wc -l

echo ""
echo "===== 7. 监听端口列表 ====="
ss -lntp

echo ""
echo "========================================="
echo "  排障完成"
echo "========================================="