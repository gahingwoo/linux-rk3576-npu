# r465: the stack (rk3588/llm 04b388c + prompt pipeline e5bad46), TaishanPi 4M, no fan, no taskset
B=~/kit-r465; mkdir -p ~/r465 && cd ~/r465
echo "boot $(cut -c1-8 /proc/sys/kernel/random/boot_id)"
run() { n=$1; e=$2; shift 2
  env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=0 CHARSIU_NPU3588_CORES=3 $e $B/charsiu_run "$@" > o.txt 2> e.txt
  echo "$r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' o.txt | tr '\n' ' ') $(grep -o 'prompt pipeline: [0-9]* rounds' e.txt | head -1) T=$(cat /sys/class/thermal/thermal_zone1/temp)"; }
for M in Qwen3-0.6B-Q4_0 Llama-3.2-1B-Instruct-Q4_0-pure Qwen3-1.7B-Q4_0; do
 for PB in 680 1360; do P=$(head -c $PB ~/kit-even/long.txt); [ $PB = 680 ] && P=$(cat ~/r435/p128.txt)
  echo "## $M PB=$PB"
  for r in 1 2 3; do
   run off CHARSIU_PREFILL_PIPE=0 ~/r440/$M.gguf -n 64 -t 4 --spec 0 -p "$P"
   run pipe "CHARSIU_PREFILL_PIPE=1 CHARSIU_PREFILL_PIPE_LAG=1" ~/r440/$M.gguf -n 64 -t 4 --spec 0 -p "$P"
  done
 done
done
for p in 0 1; do echo "ppl pipe=$p $(env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 CHARSIU_PREFILL_PIPE=$p CHARSIU_PREFILL_CHUNK=160 $B/charsiu_ppl ~/r440/Qwen3-0.6B-Q4_0.gguf ~/kit-even/long.txt -n 160 --batch 2>&1 | grep -oE 'fnv64 [0-9a-f]+|^ppl [0-9.]+' | tr '\n' ' ')"; done
echo R465DONE
