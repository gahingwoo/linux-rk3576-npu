# r466: RK3588 w8a8 from Q8_0 files vs Q4_0 (same int8 on the NPU), stack build (rk3588/llm + pipeline), TaishanPi 4M, no fan
B=~/kit-r465; mkdir -p ~/r466 && cd ~/r466
Q4=~/r440; Q8=~/r466-models
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=0 CHARSIU_NPU3588_CORES=3"
echo "boot $(cut -c1-8 /proc/sys/kernel/random/boot_id)"
for pair in "Qwen3-0.6B-Q4_0 Qwen3-0.6B-Q8_0 300" "Llama-3.2-1B-Instruct-Q4_0-pure Llama-3.2-1B-Instruct-Q8_0 300" "Qwen3-1.7B-Q4_0 Qwen3-1.7B-Q8_0 200"; do set -- $pair
  for C in long long2; do
    echo "ppl $C $1 $(env $E $B/charsiu_ppl $Q4/$1.gguf ~/r466/$C.txt -n $3 2>&1 | grep -oE 'fnv64 [0-9a-f]+|^ppl [0-9.]+' | tr '\n' ' ')"
    echo "ppl $C $2 $(env $E $B/charsiu_ppl $Q8/$2.gguf ~/r466/$C.txt -n $3 2>&1 | grep -oE 'fnv64 [0-9a-f]+|^ppl [0-9.]+' | tr '\n' ' ')"
  done
  echo "ppl long --batch $2 $(env $E $B/charsiu_ppl $Q8/$2.gguf ~/r466/long.txt -n $3 --batch 2>&1 | grep -oE 'fnv64 [0-9a-f]+|^ppl [0-9.]+' | tr '\n' ' ')"
done
P=$(cat ~/r435/p128.txt)
for pair in "Qwen3-0.6B-Q4_0 Qwen3-0.6B-Q8_0" "Llama-3.2-1B-Instruct-Q4_0-pure Llama-3.2-1B-Instruct-Q8_0" "Qwen3-1.7B-Q4_0 Qwen3-1.7B-Q8_0"; do set -- $pair
 for r in 1 2 3; do for f in $Q4/$1 $Q8/$2; do
  env $E $B/charsiu_run $f.gguf -n 64 -t 4 --spec 0 -p "$P" > o.txt 2> e.txt
  echo "$r $(basename $f) $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'staging [0-9]* ms\|prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s\|peak [0-9]* MB' o.txt | tr '\n' ' ')"
 done; done
done
echo R466DONE
