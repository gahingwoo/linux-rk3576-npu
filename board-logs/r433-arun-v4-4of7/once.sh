#!/bin/sh
# exactly one forced reset, then the normal 500 ms timeout. root. usage: once.sh LABEL KO [reps]
L=$1; KO=$2; R=${3:-5}; cd /home/woo/t
export CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_KMAX=1024 \
  CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_MAXN=262144 CHARSIU_COEF_ELEMS=65536
P=/sys/module/rocket/parameters/test_timeout_ms
rmmod rocket; insmod $KO diag_max=0 || exit 1; sleep 2
echo "[$L] ko=$(md5sum $KO | cut -c1-8) boot=$(cut -c1-8 /proc/sys/kernel/random/boot_id)"
for r in $(seq $R); do
  dmesg -C
  ./charsiu_run Qwen3-0.6B-Q4_0.gguf -n 64 -t 4 > o.x 2> e.x & PID=$!
  for w in $(seq 300); do [ $(wc -c < o.x) -gt 120 ] && break; sleep 0.05; done
  echo 1 > $P
  for w in $(seq 400); do dmesg | grep -q "timed out" && break; sleep 0.005; done
  echo 0 > $P
  wait $PID
  t=$(dmesg | grep -c "timed out"); ts=$(dmesg | grep "timed out" | sed 's/^\[ *\([0-9.]*\)\].*/\1/' | tr '\n' ' ')
  echo "  rep$r: timeouts=$t at [$ts] text=$(sed '/^\[/,$d' o.x | sha256sum | cut -c1-12) $(grep -o 'gen 64 tok in [0-9]* ms' o.x)"
done
