S(){ printf '%s\n' "$PW" | sudo -S -p "" "$@"; }
D=/sys/class/devfreq/fdab0000.npu; K=~/kit-final
S sh -c "echo 1000000000 > $D/min_freq"; sleep 1; echo "freq $(cat $D/cur_freq)"
S sh -c "for c in fdab0000 fdac0000 fdad0000; do echo auto > /sys/bus/platform/devices/\$c.npu/power/control; done"
sync
for i in $(seq 8); do
  sleep 3
  st=$(for c in fdab0000 fdac0000 fdad0000; do cat /sys/bus/platform/devices/$c.npu/power/runtime_status; done | tr '\n' ' ')
  echo "idle: $st freq $(cat $D/cur_freq)"; sync
  env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 $K/charsiu_ppl ~/r440/Qwen3-0.6B-Q4_0.gguf $K/long.txt -n 16 2>&1 | grep -o "fnv64 [0-9a-f]*"
  sync
done
S dmesg | tail -5
echo SUSPDONE
