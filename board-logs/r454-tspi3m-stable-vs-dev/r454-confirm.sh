#!/bin/bash
# r454 confirm: Qwen3-0.6B chat-list prompt time, stable vs dev, interleaved, 1 warm-up + 6 reps each
set -u
OUT=$HOME/r454-3576/confirm; mkdir -p "$OUT"
M=$HOME/r454-models/Qwen3-0.6B-Q4_0.gguf
P="List seven practical tips for keeping a small vegetable garden healthy through a hot, dry summer, one line each."
for r in 0 1 2 3 4 5 6; do
  for arm in stable dev; do
    pgrep -f '^/home/gahingwoo/kit-3576' >/dev/null && { echo "OTHER JOB"; exit 1; }
    F=$OUT/$arm.$r
    env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_CPUS=4-7 $HOME/kit-3576-$arm/charsiu_run "$M" -t 4 -p "$P" -n 128 -c 1024 --chat --temp 0 >"$F.out" 2>"$F.err"
    echo "rep$r $arm rc=$? $(grep -m1 '^\[load' "$F.out" | sed 's/.*| prompt/prompt/; s/| peak.*//') text $(grep -v '^\[' "$F.out" | md5sum | cut -c1-12)"
  done
done
