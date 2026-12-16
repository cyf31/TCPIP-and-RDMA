#!/bin/bash
# P 实例模板 (3, kv_producer, DP4xTP2) —— 完全对齐 C9 在跑真值 (MooncakeHybridConnector 纯TCP)
# kv_port=18000: 避 K8s NodePort 区间(30000-32767) 与 ADT 保留区(20000-27999)
# P 侧 KV sending 端口 = kv_port + dp_rank*2 + tp_rank ∈ 18000-18007
# $1=ASCEND_RT_VISIBLE_DEVICES  $2=engine port  $3=dp_rank
export LD_PRELOAD=/usr/lib/aarch64-linux-gnu/libjemalloc.so.2
export HCCL_IF_IP=133.118.241.3
export GLOO_SOCKET_IFNAME=enp67s0f0np0
export TP_SOCKET_IFNAME=enp67s0f0np0
export HCCL_SOCKET_IFNAME=enp67s0f0np0
export VLLM_RPC_TIMEOUT=3600000
export VLLM_EXECUTE_MODEL_TIMEOUT_SECONDS=30000
export HCCL_EXEC_TIMEOUT=204
export HCCL_CONNECT_TIMEOUT=1200
export OMP_PROC_BIND=false
export OMP_NUM_THREADS=10
export PYTORCH_NPU_ALLOC_CONF=expandable_segments:True
export VLLM_ASCEND_APPLY_DSV4_PATCH=1
# FlashComm 开关走 additional-config enable_flashcomm1 (对齐成功基线), 环境变量一律 unset
unset VLLM_ASCEND_ENABLE_FLASHCOMM1
export VLLM_PREFIX_CACHE_RETENTION_INTERVAL=4096
export HCCL_BUFFSIZE=1024
export TASK_QUEUE_ENABLE=1
export HCCL_OP_EXPANSION_MODE=AIV
export ASCEND_RT_VISIBLE_DEVICES=$1
exec vllm serve /data01/models/DeepSeek-V4-Flash-0731-w8a8 \
  --host 0.0.0.0 --port $2 \
  --served-model-name deepseek_v4 \
  --tensor-parallel-size 2 --data-parallel-size 4 --data-parallel-rank $3 \
  --data-parallel-address 133.118.241.3 --data-parallel-rpc-port 12345 \
  --enable-expert-parallel \
  --seed 1024 \
  --quantization ascend \
  --max-model-len 135000 --max-num-seqs 32 --max-num-batched-tokens 4096 \
  --gpu-memory-utilization 0.95 --block-size 32 \
  --enforce-eager \
  --trust-remote-code \
  --tokenizer-mode deepseek_v4 --tool-call-parser deepseek_v4 --enable-auto-tool-choice --reasoning-parser deepseek_v4 \
  --enable-prefix-caching --no-disable-hybrid-kv-cache-manager \
  --model-loader-extra-config '{"enable_multithread_load": true, "num_threads": 128}' \
  --speculative-config '{"method": "dspark", "num_speculative_tokens": 7, "enforce_eager": true}' \
  --async-scheduling \
  --additional-config '{"enable_cpu_binding": true, "enable_dsa_cp": true, "enable_flashcomm1": true}' \
  --kv-transfer-config '{"kv_connector":"MooncakeHybridConnector","kv_role":"kv_producer","kv_port":"18000","engine_id":"0","kv_connector_extra_config":{"prefill":{"dp_size":4,"tp_size":2},"decode":{"dp_size":8,"tp_size":1}}}'
