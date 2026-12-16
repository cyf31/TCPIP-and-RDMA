#!/usr/bin/env python3
"""3 P 侧启动器: DP4 x TP2, 4 实例, engine ports 7100-7103, 卡 0-1/2-3/4-5/6-7
   与 C9 pd_p_launch9.py 完全同构"""
import multiprocessing, subprocess, sys

DP, TP, DPADDR, RPCPORT, STARTPORT = 4, 2, '10.118.241.3', '12345', 7100

def run(vis, port, rank):
    cmd = ['bash', '/root/pd_c/pd_p_run3.sh', vis, str(port), str(rank)]
    print('[rank %d] %s' % (rank, ' '.join(cmd)), flush=True)
    subprocess.run(cmd, check=False)

if __name__ == '__main__':
    ps = []
    for i in range(DP):
        vis = ','.join(str(x) for x in range(i * TP, (i + 1) * TP))
        p = multiprocessing.Process(target=run, args=(vis, STARTPORT + i, i))
        ps.append(p); p.start()
    for p in ps: p.join()