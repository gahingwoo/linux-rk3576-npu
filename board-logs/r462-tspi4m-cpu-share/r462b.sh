B=~/kit-r462; cd ~/r462; P=$(cat ~/r435/p128.txt)
for M in Llama-3.2-1B-Instruct-Q4_0-pure Qwen3-0.6B-Q4_0; do echo "## $M default vs FRAC=0"
for r in 1 2 3; do for a in "new:" "off:CHARSIU_NPU3588_CPU_FRAC=0"; do n=${a%%:*}; e=${a#*:}
  env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=0 CHARSIU_NPU3588_CORES=3 $e $B/charsiu_run2 ~/r440/$M.gguf -n 128 -t 4 --spec 0 -p "$P" > o.txt 2> e.txt
  echo "$r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' o.txt | tr '\n' ' ') T=$(cat /sys/class/thermal/thermal_zone1/temp)"
done; done; done; echo R462BDONE
