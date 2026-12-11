# r468: the full stack at its defaults (rk3588/llm + pipeline on + staging + SDOT CPU kernels), TaishanPi 4M, no fan, no taskset
B=~/kit-r468; mkdir -p ~/r468 && cd ~/r468; P=$(cat ~/r435/p128.txt)
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=0 CHARSIU_NPU3588_CORES=3"
for M in Qwen3-0.6B-Q4_0 Llama-3.2-1B-Instruct-Q4_0-pure Qwen3-1.7B-Q4_0; do echo "## $M"
 for r in 1 2 3; do for a in "new:kit-r468:" "r465:kit-r465:CHARSIU_PREFILL_PIPE=0"; do n=$(echo $a | cut -d: -f1); k=$(echo $a | cut -d: -f2); e=$(echo $a | cut -d: -f3)
  env $E $e ~/$k/charsiu_run ~/r440/$M.gguf -n 64 -t 4 --spec 0 -p "$P" > o.txt 2> e.txt
  echo "$r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'staging [0-9]* ms\|prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s\|peak [0-9]* MB' o.txt | tr '\n' ' ')"
 done; done
done
echo "ppl $(env $E $B/charsiu_ppl ~/r440/Qwen3-0.6B-Q4_0.gguf ~/kit-even/long.txt -n 64 --batch 2>&1 | grep -oE 'fnv64 [0-9a-f]+|^ppl [0-9.]+' | tr '\n' ' ')"
echo "sampled $(env $E $B/charsiu_run ~/r440/Qwen3-0.6B-Q4_0.gguf -n 128 -t 4 --spec 0 --temp 0.7 --seed 7 -p "$P" 2>/dev/null | sed '/^\[load/,$d' | sha256sum | cut -c1-8)"
echo R468DONE
