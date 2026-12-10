S(){ printf '%s\n' "$PW" | sudo -S -p "" "$@"; }
irq7(){ S sh -c 'for i in $(grep -E "fdab|fdac|fdad" /proc/interrupts | awk "{sub(\":\",\"\",\$1); print \$1}"); do echo 80 > /proc/irq/$i/smp_affinity; done'; }
K=~/kit-clk; mkdir -p ~/r447/readme && cd ~/r447/readme
for mod in stock attach; do
  [ $mod = stock ] && f=~/r438/rocket.ko || f=~/night/rocket-attach.ko
  S rmmod rocket; S insmod $f; sleep 1; irq7; echo "== $mod $(grep -E 'fdab' /proc/interrupts | awk '{print $1}') -> $(cat /proc/irq/100/smp_affinity_list)"
  for M in ~/r440/Qwen3-0.6B-Q4_0.gguf ~/r440/Llama-3.2-1B-Instruct-Q4_0-pure.gguf ~/r440/Qwen3-1.7B-Q4_0.gguf; do
    PFILE=~/r435/p128.txt PBYTES=100000 $K/run-prompt-ab.sh $M 3 $mod:
  done
done
echo "min_freq after: $(cat /sys/class/devfreq/fdab0000.npu/min_freq)"
echo READMEDONE
