#!/bin/bash
# r454: ppl A/B stable vs dev on RK3576, interleaved, 3 reps per arm, -n 64 --batch
set -u
OUT=$HOME/r454-3576/ppl; mkdir -p "$OUT"
ENVS=(CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_CPUS=4-7 CHARSIU_THREADS=4)
CORPUS=$HOME/r454-3576/long.txt
for M in "$@"; do
  b=$(basename "$M" .gguf)
  for r in 1 2 3; do
    for arm in stable dev; do
      if pgrep -f 'charsiu_(run|ppl)' >/dev/null; then echo "OTHER JOB RUNNING, stop"; exit 1; fi
      F=$OUT/$b.$arm.$r
      t0=$(date +%s.%N)
      env "${ENVS[@]}" $HOME/kit-3576-$arm/charsiu_ppl "$M" "$CORPUS" -n 64 --batch >"$F.out" 2>"$F.err"
      rc=$?
      t1=$(date +%s.%N)
      fnv=$(sed -n 's/.*logits fnv64 \([0-9a-f]*\).*/\1/p' "$F.err" | head -1)
      ppl=$(sed -n 's/^ppl \([0-9.]*\) .*/\1/p' "$F.out" | head -1)
      npu=$(grep -c 'NPU open' "$F.err")
      echo "$b $arm rep$r rc=$rc ppl=$ppl fnv64=$fnv npu_open=$npu wall=$(echo "$t1 - $t0" | bc)s :: $(grep '^ppl' "$F.out" | head -1)"
    done
  done
done
