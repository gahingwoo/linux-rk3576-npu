K=~/kit-attn; mkdir -p ~/r450 && cd ~/r450
echo "module $(lsmod | grep '^rocket' | awk '{print $2}') irq $(cat /proc/irq/100/smp_affinity_list) gov $(cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_governor)"
P="$(head -c 680 $K/long.txt)"
env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=0 CHARSIU_NPU3588_CORES=3 CHARSIU_NPU3588_ATTN=1 CHARSIU_ATTN_NPU_CHECK=1 taskset -c 4-7 $K/charsiu_run ~/r440/Qwen3-0.6B-Q4_0.gguf -n 2 -t 4 --spec 0 -p "$P" 2> check.err > check.out
grep -E "fp16 attention" check.err | head -6
for M in Qwen3-0.6B-Q4_0 Llama-3.2-1B-Instruct-Q4_0-pure Qwen3-1.7B-Q4_0; do for at in 0 1; do
  echo "$M attn $at: $(env CHARSIU_NPU3588_ATTN=$at CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 taskset -c 4-7 $K/charsiu_ppl ~/r440/$M.gguf $K/long.txt -n 256 --batch 2>&1 | grep -oE "ppl [0-9.]+$|fp16 attention: [0-9]+ layer calls[^,]*, [^,]*, [0-9.]+ ms, [0-9]+ refused" | tail -2 | tr "\n" " ")"
done; done
for P in long p128; do
  if [ $P = long ]; then PF=$K/long.txt; PB=680; else PF=~/r435/p128.txt; PB=100000; fi
  for M in Qwen3-0.6B-Q4_0 Llama-3.2-1B-Instruct-Q4_0-pure Qwen3-1.7B-Q4_0; do
    echo "## $P"; PFILE=$PF PBYTES=$PB $K/run-prompt-ab.sh ~/r440/$M.gguf 3 attn0:CHARSIU_NPU3588_ATTN=0 attn1:CHARSIU_NPU3588_ATTN=1
  done
done
echo ATTN450DONE
