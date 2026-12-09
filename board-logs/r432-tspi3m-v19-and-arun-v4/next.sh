#!/bin/sh
# r433: one forced run per module, with the timeout diag. root.
# usage: next.sh LABEL KO [ms]
L=$1; KO=$2; MS=${3:-1}; cd /home/woo/t
export CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_KMAX=1024 \
  CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_MAXN=262144 CHARSIU_COEF_ELEMS=65536
P=/sys/module/rocket/parameters/test_timeout_ms
irqs(){ awk '/27700000.npu/{a=$2} /27708000.npu/{b=$2} END{print a+0, b+0}' /proc/interrupts; }
rmmod rocket; insmod $KO || exit 1; sleep 2
echo "[$L] ko=$(md5sum $KO | cut -c1-8) ms=$MS boot=$(cut -c1-8 /proc/sys/kernel/random/boot_id)"
gen(){ timeout 120 ./charsiu_run Qwen3-0.6B-Q4_0.gguf -n 16 -t 4 > o.x 2> e.x; echo "rc=$? text=$(sed '/^\[/,$d' o.x | sha256sum | cut -c1-12) $(grep -o 'gen 16 tok in [0-9]* ms' o.x)"; }
echo "  normal: $(gen)"
dmesg -C; dmesg -w > k.$L 2>&1 & DP=$!
set -- $(irqs); i0=$1; i1=$2
echo $MS > $P; f=$(gen); echo 0 > $P
set -- $(irqs); sleep 1; kill $DP
echo "  forced: $f irq0=$(($1-i0)) irq1=$(($2-i1)) timeouts=$(grep -c 'timed out' k.$L)"
grep -m 16 "diag" k.$L | sed 's/^\[[ 0-9.]*\] rocket //'
echo "  after: $(gen)"
