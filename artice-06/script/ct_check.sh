cat > ~/ct_check.sh << 'EOF'
#!/bin/bash
# 只读，不改任何配置。生产环境可放心跑。
c=$(cat /proc/sys/net/netfilter/nf_conntrack_count 2>/dev/null)
m=$(cat /proc/sys/net/netfilter/nf_conntrack_max 2>/dev/null)
[ -z "$m" ] && { echo "conntrack 模块未加载"; exit 1; }
awk -v c=$c -v m=$m 'BEGIN{printf "水位: %d / %d  (%.1f%%)\n", c, m, c/m*100}'

sum_ct() {
  sudo conntrack -S | awk '/^cpu=/{for(i=1;i<=NF;i++){split($i,a,"=");if(a[1]!="cpu")s[a[1]]+=a[2]}}
    END{for(k in s)printf "  %-16s %d\n",k,s[k]}' | sort
}

echo "--- 丢包计数（3 秒增量）---"
sum_ct
sleep 3
echo "--- 3 秒后 ---"
sum_ct

echo "--- 判定 ---"
sudo conntrack -S | awk '
  /^cpu=/{for(i=1;i<=NF;i++){split($i,a,"=");if(a[1]!="cpu")s[a[1]]+=a[2]}}
  END{
    d=s["drop"]+0; e=s["early_drop"]+0; i=s["insert_failed"]+0
    if (i>0)       print "→ insert_failed 在涨：NAT 端口冲突，扩表无效，扩 SNAT 地址池"
    else if (d>0)  print "→ drop 在涨（early_drop=" e "）：表满，扩表/降超时有效"
    else           print "→ 计数未涨：不是 conntrack 的问题，往别处查"
  }'
EOF
chmod +x ~/ct_check.sh
sudo bash ~/ct_check.sh