#!/bin/sh
# r500: RK3576 Qwen3-0.6B Q8_0 + step table + the default int8 mix, ATTN_PV_FMA 1 vs 0
cd /home/gahingwoo/zoo-kit
M=/home/gahingwoo/zoo/Qwen3-0.6B-Q8_0.gguf
RUN=/opt/charsiu/charsiu_run
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_KMAX=1024 CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_MAXN=262144 CHARSIU_COEF_ELEMS=65536 CHARSIU_CPUS=4-7 CHARSIU_KV16=1"
echo "# r500 $(date -u +%FT%TZ) $(uname -r) charsiu $($RUN --version 2>&1 | head -1)"
for fma in 1 0; do
  echo "## ATTN_PV_FMA=$fma"
  for r in 1 2; do
    env $E CHARSIU_ATTN_PV_FMA=$fma $RUN $M -f long.txt -n 128 --spec 0 --ignore-eos -c 2048 -t 4 2>&1 | grep -E '^\[load|int8|steps' | sed "s/^/#  rep $r: /"
  done
  CHARSIU_RUN=$RUN sh chat_quality.sh $M $E CHARSIU_ATTN_PV_FMA=$fma 2>&1 | grep -vE '^PASS'
done
echo R500DONE
