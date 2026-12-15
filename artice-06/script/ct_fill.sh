cat > ~/ct_fill.sh << 'EOF'
#!/bin/bash
# 128 上：用短连接灌满表，同时采样丢包计数
FAKE_IP=${1:-10.99.99.9}             # 必须用假地址，见下方说明
PORT=${PORT:-8000}
N=${N:-400}

echo "== 灌表前 =="
sysctl net.netfilter.nf_conntrack_count net.netfilter.nf_conntrack_max
sudo conntrack -L | grep -c "$FAKE_IP" | awk '{print "表里业务条目:", $1}'

for i in $(seq 1 "$N"); do
  curl -s -m 2 -o /dev/null "http://${FAKE_IP}:${PORT}/"
done

echo "== 灌表后 =="
sysctl net.netfilter.nf_conntrack_count net.netfilter.nf_conntrack_max
sudo conntrack -S | awk '/^cpu=/{for(i=1;i<=NF;i++){split($i,a,"=");if(a[1]!="cpu")s[a[1]]+=a[2]}}END{for(k in s)printf "%-16s %d\n",k,s[k]}' | sort
EOF
chmod +x ~/ct_fill.sh
sudo bash ~/ct_fill.sh 10.99.99.9