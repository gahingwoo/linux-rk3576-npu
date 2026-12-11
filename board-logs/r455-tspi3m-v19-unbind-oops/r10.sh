#!/bin/sh
# r10 rewrite: N greedy generations on the NPU, each starting with npu0 off.
# Run as root.  usage: r10.sh LABEL N
L=${1:-X}; N=${2:-30}; cd /home/gahingwoo/t
export CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_KMAX=1024 \
  CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_MAXN=262144 CHARSIU_COEF_ELEMS=65536
st(){ awk '$1=="npu0"{print $2}' /sys/kernel/debug/pm_genpd/pm_genpd_summary; }
D0=$(dmesg | wc -l); fail=0; off=0; : > hashes.$L
for i in $(seq $N); do
  for w in $(seq 50); do [ "$(st)" = off-0 ] && break; sleep 0.1; done
  [ "$(st)" = off-0 ] && off=$((off+1))
  ./charsiu_run Qwen3-0.6B-Q4_0.gguf -n 64 -t 4 > o.txt 2> e.txt || fail=$((fail+1))
  grep -q "NPU open" e.txt || echo "run $i: NPU NOT OPEN" 
  sed '/^\[/,$d' o.txt | sha256sum | cut -c1-12 >> hashes.$L
  [ $i = 1 ] && grep "^\[load" o.txt
done
NEW=$(dmesg | tail -n +$((D0+1)))
t=$(echo "$NEW" | grep -c -i "timed out\|timeout"); m=$(echo "$NEW" | grep -c -i "iommu\|page fault"); s=$(echo "$NEW" | grep -c -i "serror")
echo "[$L] kernel=$(uname -r) rocket=$(md5sum /lib/modules/$(uname -r)/kernel/drivers/accel/rocket/rocket.ko | cut -c1-8) dtb=$(md5sum /sys/firmware/fdt | cut -c1-8) boot=$(cut -c1-8 /proc/sys/kernel/random/boot_id) runs=$N fail=$fail npu0_off_before=$off/$N hashes= $(sort hashes.$L | uniq -c | tr '\n' ' ') timeouts=$t iommu=$m serror=$s"
echo "$NEW" | grep -i -E "rocket|iommu|npu|serror" | head -5
