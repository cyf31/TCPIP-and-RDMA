#!/usr/bin/env python3
"""4 D 侧启动器 (双 consumer + TP/maxlen 支持版, 对齐 C10)
   用法: python3 pd_d_launch4.py <engine_id> <kv_port> [start_port] [dp_size] [card_offset] [rpc_port] [decode_dp] [tp_size] [max_model_len]
   - 单组基线: eid=2 kv=30200 start 7100 dp 8 offset 0 rpc 12345 decode_dp=8 tp=1 mlen=135000
   - 双 consumer(阶段1, DP4xTP1, 显存受限短 max-len):
     D-A: eid=2 kv=30200 start 7100 dp 4 offset 0 rpc 12345 decode_dp=4 tp=1 mlen=16384 (卡0-3)
     D-B: eid=3 kv=30204 start 7200 dp 4 offset 4 rpc 12346 decode_dp=4 tp=1 mlen=16384 (卡4-7)
   卡映射: 组内引擎 i 占卡 [offset+i*tp, offset+i*tp+tp-1]
   4 的 kv_port=30200: 仅 30003(kube-proxy NodePort) 被占, 30200-30207 空闲已核"""
import multiprocessing, subprocess, sys

ENGINE_ID = sys.argv[1] if len(sys.argv) > 1 else '2'
KV_PORT = sys.argv[2] if len(sys.argv) > 2 else '30200'
STARTPORT = int(sys.argv[3]) if len(sys.argv) > 3 else 7100
DP = int(sys.argv[4]) if len(sys.argv) > 4 else 8
OFFSET = int(sys.argv[5]) if len(sys.argv) > 5 else 0
RPC = sys.argv[6] if len(sys.argv) > 6 else '12345'
DECODE_DP = sys.argv[7] if len(sys.argv) > 7 else '8'
TP = int(sys.argv[8]) if len(sys.argv) > 8 else 1
MLEN = sys.argv[9] if len(sys.argv) > 9 else '135000'
NPG = sys.argv[10] if len(sys.argv) > 10 else 'true'

def run(vis, port, rank):
    cmd = ['bash', '/root/pd_c/pd_d_run4.sh', vis, str(port), str(rank), ENGINE_ID, KV_PORT, str(DP), RPC, DECODE_DP, str(TP), MLEN, NPG]
    print('[D group %s/%s rank %d] %s' % (ENGINE_ID, KV_PORT, rank, ' '.join(cmd)), flush=True)
    subprocess.run(cmd, check=False)

if __name__ == '__main__':
    ps = []
    for i in range(DP):
        vis = ','.join(str(OFFSET + i * TP + t) for t in range(TP))
        p = multiprocessing.Process(target=run, args=(vis, STARTPORT + i, i))
        ps.append(p); p.start()
    for p in ps: p.join()