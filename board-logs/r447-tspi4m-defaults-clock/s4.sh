S(){ printf '%s\n' "$PW" | sudo -S -p "" "$@"; }
irq7(){ S sh -c 'for i in $(grep -E "fdab|fdac|fdad" /proc/interrupts | awk "{sub(\":\",\"\",\$1); print \$1}"); do echo 80 > /proc/irq/$i/smp_affinity; done'; grep -E "fdab|fdac|fdad" /proc/interrupts | awk '{print $1}' | tr -d : | while read i; do printf "irq%s->%s " $i $(cat /proc/irq/$i/smp_affinity_list); done; echo; }
swap(){ S rmmod rocket && S insmod "$1" && sleep 1 && irq7 && ls /dev/accel/accel0; }
K=~/kit-night; M06=~/r440/Qwen3-0.6B-Q4_0.gguf; M1=~/r440/Llama-3.2-1B-Instruct-Q4_0-pure.gguf; M17=~/r440/Qwen3-1.7B-Q4_0.gguf
cd ~/r447
echo "== 4a attach correctness"; swap ~/night/rocket-attach.ko; S dmesg | tail -5
cd $K
o() { echo "$*: $(env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 "$@" 2>&1 | grep -o -E "fnv64 [0-9a-f]*|[0-9]+ refused" | tr "\n" " ")"; }
for M in $M06 $M1 $M17; do for c in 1 3; do for md in "" --batch; do
  o CHARSIU_NPU3588_CORES=$c ./charsiu_ppl $M long.txt -n 64 $md
  o CHARSIU_NPU3588_CORES=$c CHARSIU_NPU3588_KDIAG=1 CHARSIU_NPU3588_FUSE=1 CHARSIU_NPU3588_HOST_POOL=1 CHARSIU_NPU3588_STREAM_ROWS=8 ./charsiu_ppl $M long.txt -n 64 $md
done; done; done
cd ~/r447
echo "== 4b interleaved"
for blk in stock attach stock attach; do
  [ $blk = stock ] && swap ~/r438/rocket.ko || swap ~/night/rocket-attach.ko
  echo "== $blk"; $K/rk3588_gemm_bench --k 32 --n 96 --m 1 --layout 1x1 --queue 1 --cores 3 --reps 200 2>&1 | grep '^bench'
  for M in $M06 $M1 $M17; do $K/run-prompt-ab.sh $M 1 $blk-base: $blk-pool:CHARSIU_NPU3588_HOST_POOL=1; done
done
S dmesg | grep -iE "rocket|iommu|npu|WARN|timed out" | tail -20
echo S4DONE
