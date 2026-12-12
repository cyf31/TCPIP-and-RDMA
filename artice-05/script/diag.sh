#!/bin/bash

# 用法: ./diag.sh 192.168.164.129 8000

IP=$1; PORT=$2

[ -z "$IP" ] && { echo "用法: $0 <IP> <PORT>"; exit 1; }



echo "=== 1. ICMP ==="

ping -c2 -W1 $IP >/dev/null 2>&1 && echo "通" || echo "不通（可能被禁 ping，继续）"



echo "=== 2. ARP（同网段可达性）==="

ip neigh show $IP 2>/dev/null | grep -qi reachable \

  && echo "有条目 → 主机存活" || echo "无条目 → 机器可能不在/不存活"



echo "=== 3. TCP 端口（看 refused 还是 timeout）==="

s=$(date +%s%N)

timeout 3 bash -c "exec 3<>/dev/tcp/$IP/$PORT" 2>/dev/null && rc=0 || rc=$?

e=$(date +%s%N)

if [ $rc -eq 0 ]; then

  echo "端口可连 ✅"

elif [ $rc -eq 124 ]; then

  echo "超时（timed out，errno 110 类）→ 查链路：iptables/安全组/路由"

else

  echo "被拒绝（refused，exit=$rc，耗时 $(( (e-s)/1000000 ))ms）→ 查本机：服务与监听地址"

fi



echo "=== 4. Wireshark 对照 ==="

echo "抓包过滤: host $IP and port $PORT"

echo "显示过滤: tcp.flags.reset == 1   或   tcp.analysis.retransmission"