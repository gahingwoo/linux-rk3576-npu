S(){ printf '%s\n' "$PW" | sudo -S -p "" "$@"; }
D=/sys/class/devfreq/fdab0000.npu
for c in fdab0000 fdac0000 fdad0000; do [ "$(cat /sys/bus/platform/devices/$c.npu/power/control)" = on ] || { echo NOT-PINNED; exit 1; }; done
K=~/kit-final; mkdir -p ~/r447/pin && cd ~/r447/pin
for rep in 1 2 3; do for mode in ondemand pinned; do
  if [ $mode = pinned ]; then S sh -c "echo 1000000000 > $D/min_freq"; else S sh -c "echo 200000000 > $D/min_freq"; fi
  sleep 2
  for M in ~/r440/Qwen3-0.6B-Q4_0.gguf ~/r440/Llama-3.2-1B-Instruct-Q4_0-pure.gguf ~/r440/Qwen3-1.7B-Q4_0.gguf; do
    $K/run-prompt-ab.sh $M 1 $mode-$(basename $M | cut -c1-8): | grep -v '^#' | sed "s/^1/$rep/"
  done
done; done
S sh -c "echo 200000000 > $D/min_freq"; cat $D/trans_stat | tail -3
