K=~/kit-pf; mkdir -p ~/r457/pf && cd ~/r457/pf
P=$(cat ~/r435/p128.txt)
for M in Qwen3-0.6B-Q4_0 Llama-3.2-1B-Instruct-Q4_0-pure Qwen3-1.7B-Q4_0; do
 echo "## $M"
 for r in 1 2 3 4; do for arm in "new:env" "old:env CHARSIU_POOL_FAST=0" "pin47:taskset -c 4-7"; do n=${arm%%:*}; pre=${arm#*:}
  env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=0 CHARSIU_NPU3588_CORES=3 $pre $K/charsiu_run ~/r440/$M.gguf -n 64 -t 4 --spec 0 -p "$P" > $n.out 2> $n-$r.err
  echo "$r $n $(sed "/^\[load/,\$d" $n.out | sha256sum | cut -c1-8) $(grep -o "prompt [0-9]* tok in [0-9]* ms\|gen 64 tok in [0-9]* ms, [0-9.]* tok/s" $n.out | tr "\n" " ")"
 done; done
 grep -h "pool's\|pool on" new-1.err old-1.err | sort -u
done
echo PFDONE
