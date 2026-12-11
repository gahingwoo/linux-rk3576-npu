#!/bin/sh
# kill / unbind while tokens are being generated (wait for the first token on stdout). root.
L=$1; cd /home/gahingwoo/t
export CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_KMAX=1024 \
  CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_MAXN=262144 CHARSIU_COEF_ELEMS=65536
DRV=/sys/bus/platform/drivers/rocket
st(){ awk '$1=="npu0"||$1=="npu1"{printf "%s=%s ", $1, $2}' /sys/kernel/debug/pm_genpd/pm_genpd_summary; }
gen(){ timeout 120 ./charsiu_run Qwen3-0.6B-Q4_0.gguf -n ${1:-16} -t 4 > o.x 2> e.x; rc=$?
  echo "rc=$rc text=$(sed '/^\[/,$d' o.x | sha256sum | cut -c1-12) $(grep -o 'gen [0-9]* tok in [0-9]* ms' o.x)"; }
klog(){ dmesg | grep -v -E "Bluetooth|rfkill|eth0|wlan" | grep -i -E "rocket|iommu|npu|warn|bug|oops|serror|stall|hung|fault" | sed 's/^\[[ 0-9.]*\] //' | sed 's/0x[0-9a-f]*/X/g' | sort | uniq -c | head -8; }
startgen(){ : > o.z; ./charsiu_run Qwen3-0.6B-Q4_0.gguf -n 3000 --ignore-eos -t 4 > o.z 2> e.z & P=$!
  for w in $(seq 300); do [ $(wc -c < o.z) -gt 200 ] && break; sleep 0.1; done; }
dmesg -C
echo "[$L] boot=$(cut -c1-8 /proc/sys/kernel/random/boot_id) rocket=$(md5sum /lib/modules/$(uname -r)/kernel/drivers/accel/rocket/rocket.ko | cut -c1-8)"
for i in 1 2 3 4 5 6 7 8 9 10; do
  startgen; sleep 0.$i; b=$(wc -c < o.z); kill -9 $P; wait $P 2>/dev/null; r=$?
  sleep 1.5; echo "  kill$i after ${b}B of text, wait rc=$r: $(st)"
done
echo "[after-kill] $(gen)"; klog; dmesg -C
for c in 27700000.npu 27708000.npu; do
  echo "== unbind $c while generating"
  startgen; b=$(wc -c < o.z); echo $c > $DRV/unbind; echo "  unbind rc=$? at ${b}B"
  sleep 3; kill -0 $P 2>/dev/null && echo "  still generating after unbind: $(wc -c < o.z)B" 
  kill -9 $P; wait $P 2>/dev/null; echo "  killed, rc=$?; stderr tail: $(tail -1 e.z | cut -c1-120)"
  echo "  [one core] $(gen)"
  echo $c > $DRV/bind; sleep 2; echo "  [rebound] $(gen)"; klog; dmesg -C
done
echo "[final] $(gen 64) $(st)"
