# r471: RK3576 prompt chunking (even cut, chunk 160) on the 3M, no fan, cool gate 65 C; binary = rk3588/llm 91f9b4c
B=~/kit-r471; mkdir -p ~/r471 && cd ~/r471
cool() { w=0; while [ $(cat /sys/class/thermal/thermal_zone1/temp) -gt 65000 ] && [ $w -lt 180 ]; do sleep 3; w=$((w+3)); done; }
echo "boot $(cut -c1-8 /proc/sys/kernel/random/boot_id) gov $(cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_governor)"
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_CPUS=4-7"
for M in Qwen3-0.6B-Q4_0 Llama-3.2-1B-Instruct-Q4_0-pure Qwen3-1.7B-Q4_0; do
 for PB in 580 740 1160 1470; do P=$(head -c $PB ~/r469/long.txt); echo "## $M PB=$PB"
  for r in 1 2; do for a in "A:CHARSIU_PREFILL_EVEN=0 CHARSIU_PREFILL_CHUNK=80" "B:CHARSIU_PREFILL_EVEN=1 CHARSIU_PREFILL_CHUNK=80" "C:CHARSIU_PREFILL_EVEN=1 CHARSIU_PREFILL_CHUNK=160"; do n=${a%%:*}; e=${a#*:}; cool
   env $E $e $B/charsiu_run ~/r454-models/$M.gguf -n 32 -t 4 --spec 0 -p "$P" > o.txt 2> e.txt
   echo "$r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' o.txt | tr '\n' ' ') $(grep -o 'widths [^)]*)' e.txt | head -1) T=$(cat /sys/class/thermal/thermal_zone1/temp)"
  done; done
 done
done; echo R471DONE
