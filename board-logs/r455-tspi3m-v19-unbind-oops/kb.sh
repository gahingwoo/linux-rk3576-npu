#!/bin/sh
# SIGKILL mid-inference and core unbind/rebind. root. usage: kb.sh LABEL
L=$1; cd /home/gahingwoo/t
export CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_KMAX=1024 \
  CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_MAXN=262144 CHARSIU_COEF_ELEMS=65536
DRV=/sys/bus/platform/drivers/rocket
st(){ awk '$1=="npu0"||$1=="npu1"{printf "%s=%s ", $1, $2}' /sys/kernel/debug/pm_genpd/pm_genpd_summary; }
gen(){ timeout 120 ./charsiu_run Qwen3-0.6B-Q4_0.gguf -n ${1:-16} -t 4 > o.x 2> e.x; rc=$?
  echo "rc=$rc text=$(sed '/^\[/,$d' o.x | sha256sum | cut -c1-12) npu=$(grep -c 'NPU open' e.x) $(grep -o 'gen [0-9]* tok in [0-9]* ms' o.x)"; }
klog(){ dmesg | grep -v -E "Bluetooth|rfkill|eth0|wlan" | grep -i -E "rocket|iommu|npu|warn|bug|oops|serror|stall|hung" | sed 's/^\[[ 0-9.]*\] //' | sort | uniq -c | head -8; }
dmesg -C
echo "[$L] boot=$(cut -c1-8 /proc/sys/kernel/random/boot_id) rocket=$(md5sum /lib/modules/$(uname -r)/kernel/drivers/accel/rocket/rocket.ko | cut -c1-8)"
echo "[base] $(gen)"
echo "== SIGKILL mid-inference x10 (kill at 1.5..3.3 s, staging is ~4-8 s, so some during staging, some during generation)"
for i in 1 2 3 4 5 6 7 8 9 10; do
  ./charsiu_run Qwen3-0.6B-Q4_0.gguf -n 400 --ignore-eos -t 4 > /dev/null 2>&1 & P=$!
  d=$(awk "BEGIN{print 1.5+($i-1)*0.2}"); [ $i -gt 5 ] && d=$(awk "BEGIN{print 9+$i}")
  sleep $d; kill -9 $P; wait $P 2>/dev/null
  sleep 2; echo "  kill$i at ${d}s: $(st)"
done
echo "[after-kill] $(gen)"; klog; dmesg -C
echo "== unbind core 0 idle"
echo 27700000.npu > $DRV/unbind; sleep 1; ls /dev/accel/; echo "[core1 only] $(gen)"
echo 27700000.npu > $DRV/bind; sleep 2; echo "[rebound] $(gen)"; klog; dmesg -C
echo "== unbind core 1 idle"
echo 27708000.npu > $DRV/unbind; sleep 1; echo "[core0 only] $(gen)"
echo 27708000.npu > $DRV/bind; sleep 2; echo "[rebound] $(gen)"; klog; dmesg -C
echo "== unbind core 0 DURING inference"
./charsiu_run Qwen3-0.6B-Q4_0.gguf -n 200 --ignore-eos -t 4 > o.y 2> e.y & P=$!
sleep 12; echo 27700000.npu > $DRV/unbind; echo "  unbind rc=$?"
wait $P; echo "  inflight rc=$? $(grep -o 'gen [0-9]* tok in [0-9]* ms' o.y)"; tail -2 e.y | cut -c1-160
echo "[core1 only after] $(gen)"
echo 27700000.npu > $DRV/bind; sleep 2; echo "[rebound] $(gen)"; klog
echo "[final] $(gen 64) $(st)"
