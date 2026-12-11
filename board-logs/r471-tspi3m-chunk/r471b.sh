K=~/kit-r471b; cd ~/r471
cool() { w=0; while [ $(cat /sys/class/thermal/thermal_zone1/temp) -gt 65000 ] && [ $w -lt 180 ]; do sleep 3; w=$((w+3)); done; }
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_CPUS=4-7"
for M in Qwen3-0.6B-Q4_0 Qwen3-1.7B-Q4_0; do for PB in 580 1160; do P=$(head -c $PB ~/r469/long.txt); echo "## $M $PB"
 for r in 1 2; do for a in "default:" "old:CHARSIU_PREFILL_EVEN=0 CHARSIU_PREFILL_CHUNK=80"; do n=${a%%:*}; e=${a#*:}; cool
  env $E $e $K/charsiu_run ~/r454-models/$M.gguf -n 32 -t 4 --spec 0 -p "$P" > o.txt 2> e.txt
  echo "$r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'prompt [0-9]* tok in [0-9]* ms' o.txt) $(grep -o 'widths [^)]*)' e.txt | head -1)"
 done; done; done; done; echo R471BDONE
