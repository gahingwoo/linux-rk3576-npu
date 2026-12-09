#!/bin/sh
# forced job timeouts, r429 protocol. Run as root. usage: tT.sh LABEL MODULE
L=$1; KO=$2; cd /home/woo/t
export CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_KMAX=1024 \
  CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_MAXN=262144 CHARSIU_COEF_ELEMS=65536
P=/sys/module/rocket/parameters/test_timeout_ms
st(){ awk '$1=="npu0"{print $2}' /sys/kernel/debug/pm_genpd/pm_genpd_summary; }
run(){ D0=$(dmesg | wc -l)
  timeout 120 ./charsiu_run Qwen3-0.6B-Q4_0.gguf -n 16 -t 4 > o.txt 2> e.txt; rc=$?
  h=$(sed '/^\[/,$d' o.txt | sha256sum | cut -c1-12)
  N=$(dmesg | tail -n +$((D0+1)))
  echo "$rc $h (t=$(echo "$N" | grep -c -i 'timed out\|timeout') mmu=$(echo "$N" | grep -c -i 'iommu\|page fault') stall=$(echo "$N" | grep -c 'Enable stall request timed out') serr=$(echo "$N" | grep -c -i serror))"; }
rmmod rocket || exit 1
insmod $KO || exit 1
sleep 2
echo "[$L] rocket=$(md5sum $KO | cut -c1-8) boot=$(cut -c1-8 /proc/sys/kernel/random/boot_id)"
echo "[base1] $(run)  npu0=$(st)"
echo "[base2] $(run)  npu0=$(st)"
for a in 1 2 3 4 5 6; do
  echo 1 > $P; f=$(run); echo 0 > $P
  if [ $a -le 3 ]; then sleep 2; w="wait2s"; s=" | after 2 s: npu0=$(st)"; else w="nowait"; s=""; fi
  echo "[arm$a $w] forced: $f$s | next: $(run)"
done
dmesg | tail -n 300 | grep -i -E "rocket|rk_iommu|iommu" | sort | uniq -c | sort -rn | head -8
