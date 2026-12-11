K=~/kit-attn; mkdir -p ~/r452 && cd ~/r452
echo "module $(lsmod | grep '^rocket' | awk '{print $2}') irq $(cat /proc/irq/100/smp_affinity_list) gov $(cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_governor)"
for M in Qwen3-0.6B-Q4_0 Llama-3.2-1B-Instruct-Q4_0-pure Qwen3-1.7B-Q4_0; do for f in 1 0; do
  echo "$M reuse $f: $(env CHARSIU_NPU3588_DATA_REUSE=$f CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 $K/charsiu_ppl ~/r440/$M.gguf $K/long.txt -n 64 --batch 2>&1 | grep -oE "fnv64 [0-9a-f]*|[0-9]+ refused" | sort -u | tr "\n" " ")"
done; done
for P in long p128; do
  if [ $P = long ]; then PF=$K/long.txt; PB=680; else PF=~/r435/p128.txt; PB=100000; fi
  for M in Qwen3-0.6B-Q4_0 Llama-3.2-1B-Instruct-Q4_0-pure Qwen3-1.7B-Q4_0; do
    echo "## $P"; PFILE=$PF PBYTES=$PB $K/run-prompt-ab.sh ~/r440/$M.gguf 3 reuse0:CHARSIU_NPU3588_DATA_REUSE=0 reuse1:CHARSIU_NPU3588_DATA_REUSE=1
  done
done

echo "failures: $(cat ~/r452/pab-*.err | grep -c 'failed')"
grep -h "DATA_REUSE on" ~/r452/pab-reuse1-1.err | head -2
echo REUSEDONE
