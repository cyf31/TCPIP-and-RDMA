#!/bin/bash
# 3 长驻容器 (kv_producer) —— 对齐 C9 pd9, 改容器名/镜像tag为 3 本地已有 tag
docker rm -f pd3 2>/dev/null || true
docker run -d --name pd3 --runtime=ascend --network=host --privileged \
  --device=/dev/davinci0 --device=/dev/davinci1 --device=/dev/davinci2 --device=/dev/davinci3 \
  --device=/dev/davinci4 --device=/dev/davinci5 --device=/dev/davinci6 --device=/dev/davinci7 \
  --device=/dev/davinci_manager --device=/dev/devmm_svm --device=/dev/hisi_hdc \
  -v /usr/local/dcmi:/usr/local/dcmi \
  -v /usr/local/bin/npu-smi:/usr/local/bin/npu-smi \
  -v /usr/local/Ascend/driver/lib64:/usr/local/Ascend/driver/lib64 \
  -v /usr/local/Ascend/driver/version.cfg:/usr/local/Ascend/driver/version.cfg \
  -v /etc/ascend_install.info:/etc/ascend_install.info \
  -v /etc/hccn.conf:/etc/hccn.conf \
  -v /dev/infiniband:/dev/infiniband \
  -v /data01/models/DeepSeek-V4-Flash-0731-w8a8:/data01/models/DeepSeek-V4-Flash-0731-w8a8 \
  -v /root/pd_c:/root/pd_c \
  quay.io/ascend/vllm-ascend:DeepSeekV4-flash-0731 bash -c 'sleep infinity'