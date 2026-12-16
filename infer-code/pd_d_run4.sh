#!/bin/bash
# D 实例模板 (4, kv_consumer) —— 完全对齐 C10 在跑真值 (MooncakeHybridConnector 纯TCP, 无 use_ascend_direct)
# $1=ASCEND_RT_VISIBLE_DEVICES(可逗号分隔多卡)  $2=engine port  $3=dp_rank  $4=engine_id  $5=kv_port  $6=dp_size(默认8)
# $7=dp_rpc_port(默认12345)  $8=decode_dp_size(默认8)  $9=tp_size(默认1)  ${10}=max_model_len(默认135000)  ${11}=enable_npugraph_ex(默认true)
# 阶段0 单组: DP8xTP1 全卡 eid2 kv30200 rpc12345 max-len 135000 (与 C10 运行一致)
export LD_PRELOAD=/usr/lib/aarch64-linux-gnu/libjemalloc.so.2
export HCCL_IF_IP=133.118.241.4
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
# D 节点: FlashComm v1 要求 tp_size>1, PD 分离须 unset (阶段0 TP1 必须; TP2 亦保持 unset 与基线一致)
unset VLLM_ASCEND_ENABLE_FLASHCOMM1
export HCCL_BUFFSIZE=1024
export TASK_QUEUE_ENABLE=1
export HCCL_OP_EXPANSION_MODE=AIV
export ASCEND_RT_VISIBLE_DEVICES=$1
exec vllm serve /data01/models/DeepSeek-V4-Flash-0731-w8a8 \
  --host 0.0.0.0 --port $2 \
  --served-model-name deepseek_v4 \
  --tensor-parallel-size ${9:-1} --data-parallel-size ${6:-8} --data-parallel-rank $3 \
  --data-parallel-address 133.118.241.4 --data-parallel-rpc-port ${7:-12345} \
  --enable-expert-parallel \
  --seed 1024 \
  --quantization ascend \
  --max-model-len ${10:-135000} --max-num-seqs 32 --max-num-batched-tokens 256 \
  --gpu-memory-utilization 0.95 --block-size 32 \
  --async-scheduling \
  --trust-remote-code \
  --tokenizer-mode deepseek_v4 --tool-call-parser deepseek_v4 --enable-auto-tool-choice --reasoning-parser deepseek_v4 \
  --no-disable-hybrid-kv-cache-manager \
  --model-loader-extra-config '{"enable_multithread_load": true, "num_threads": 128}' \
  --speculative-config '{"method": "dspark", "num_speculative_tokens": 7, "enforce_eager": true}' \
  --compilation-config '{"cudagraph_mode": "FULL_DECODE_ONLY"}' \
  --additional-config "{\"ascend_compilation_config\": {\"enable_npugraph_ex\": ${11:-true}, \"enable_static_kernel\": false}, \"enable_cpu_binding\": true, \"enable_dsa_cp\": false, \"multistream_overlap_shared_expert\": true}" \
  --kv-transfer-config "{\"kv_connector\":\"MooncakeHybridConnector\",\"kv_role\":\"kv_consumer\",\"kv_port\":\"$5\",\"engine_id\":\"$4\",\"kv_connector_extra_config\":{\"prefill\":{\"dp_size\":4,\"tp_size\":2},\"decode\":{\"dp_size\":${8:-8},\"tp_size\":${9:-1}}}}"