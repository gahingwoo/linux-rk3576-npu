#!/bin/sh
# one forced run with full kernel capture. root. usage: one.sh LABEL
L=$1; cd /home/woo/t
export CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_KMAX=1024 \
  CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_MAXN=262144 CHARSIU_COEF_ELEMS=65536
P=/sys/module/rocket/parameters/test_timeout_ms
dmesg -C; dmesg -w > k.$L 2>&1 & DP=$!
echo 1 > $P; timeout 120 ./charsiu_run Qwen3-0.6B-Q4_0.gguf -n 16 -t 4 > o.$L 2> e.$L; echo rc=$?; echo 0 > $P
sleep 1; kill $DP
echo "text: $(sed '/^\[/,$d' o.$L | sha256sum | cut -c1-12)"; grep "^\[load" o.$L
echo "--- kernel lines by kind:"; sed 's/^\[[ 0-9.]*\] //' k.$L | sed 's/0x[0-9a-f]*/X/g' | sort | uniq -c | sort -rn | head -8
echo "--- charsiu stderr (non-routine):"; grep -v -E "^charsiu: (Qwen|this thread|cpu4|the pool|prompt batched|NPU open)" e.$L | sort | uniq -c | sort -rn | head -10
