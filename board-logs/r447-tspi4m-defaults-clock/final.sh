S(){ printf '%s\n' "$PW" | sudo -S -p "" "$@"; }
K=~/kit-final; M06=~/r440/Qwen3-0.6B-Q4_0.gguf; M1=~/r440/Llama-3.2-1B-Instruct-Q4_0-pure.gguf; M17=~/r440/Qwen3-1.7B-Q4_0.gguf
cd $K
echo "== F1 new defaults, correctness (rocket-attach loaded)"
o() { echo "$*: $(env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 "$@" 2>&1 | grep -o -E "fnv64 [0-9a-f]*|[0-9]+ refused|host pool [a-z]*|up to [0-9]+ rows stream" | sort -u | tr "\n" " ")"; }
for M in $M06 $M1 $M17; do for c in 1 3; do for md in "" --batch; do
  o CHARSIU_NPU3588_CORES=$c ./charsiu_ppl $M long.txt -n 64 $md
done; done; done
for k in 2 4 6; do o CHARSIU_PREFILL_CHUNK=$k CHARSIU_NPU3588_CORES=3 ./charsiu_ppl $M06 long.txt -n 64 --verify; done
mkdir -p ~/r447/final && cd ~/r447/final
echo "== F2 decode, old defaults named vs new defaults named, 3 reps"
for M in $M06 $M1 $M17; do $K/run-prompt-ab.sh $M 3 old:CHARSIU_NPU3588_HOST_POOL=0,CHARSIU_NPU3588_STREAM_ROWS=0 new:CHARSIU_NPU3588_HOST_POOL=1,CHARSIU_NPU3588_STREAM_ROWS=8 dflt: ; done
echo "== F3 speculation with the new defaults, 0.6B and 1.7B"
$K/run-spec-ab.sh $M06 2 plain:CHARSIU_SPEC=0 s5:CHARSIU_SPEC=5 auto:CHARSIU_SPEC=auto
$K/run-spec-ab.sh $M17 2 plain:CHARSIU_SPEC=0 s5:CHARSIU_SPEC=5
echo "== F4 robustness (attach): autosuspend between runs"
cd $K
for i in $(seq 6); do o CHARSIU_NPU3588_CORES=3 ./charsiu_ppl $M06 long.txt -n 16; sleep 2; cat /sys/bus/platform/devices/fdab0000.npu/power/runtime_status; done
echo "== F4 two processes at once"
(env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 ./charsiu_ppl $M06 long.txt -n 64 2>&1 | grep -o "fnv64 [0-9a-f]*" | sed "s/^/A /") &
(env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 ./charsiu_ppl $M06 long.txt -n 64 2>&1 | grep -o "fnv64 [0-9a-f]*" | sed "s/^/B /") &
wait
echo "== F4 kill -9 one of two"
(env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 ./charsiu_ppl $M17 long.txt -n 64 2>&1 | grep -o "fnv64 [0-9a-f]*" | sed "s/^/keep /") &
env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 ./charsiu_ppl $M06 long.txt -n 64 >/dev/null 2>&1 & V=$!
sleep 8; kill -9 $V; wait
echo "== F4 file after file"
for M in $M06 $M17 $M06; do o CHARSIU_NPU3588_CORES=3 ./charsiu_ppl $M long.txt -n 64; done
echo "== F4 rmmod with a domain attached, 3 times"
for i in 1 2 3; do S rmmod rocket && S insmod ~/night/rocket-attach.ko && sleep 1 && S sh -c 'for i in $(grep -E "fdab|fdac|fdad" /proc/interrupts | awk "{sub(\":\",\"\",\$1); print \$1}"); do echo 80 > /proc/irq/$i/smp_affinity; done'; o CHARSIU_NPU3588_CORES=3 ./charsiu_ppl $M06 long.txt -n 64; done
S dmesg | grep -iE "WARN|timed out|iommu|Oops|BUG|fault" | tail -10; echo "dmesg-check-done"
echo FINALDONE
