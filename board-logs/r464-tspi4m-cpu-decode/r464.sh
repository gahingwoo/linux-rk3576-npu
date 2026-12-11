# r464: wf/r88-cpu-decode (05d1421): decode on the A76 from the gguf's q4_0 with SDOT, prompt on the NPU. TaishanPi 4M, no fan, no taskset
B=~/kit-r464; mkdir -p ~/r464 && cd ~/r464
echo "boot $(cut -c1-8 /proc/sys/kernel/random/boot_id) gov $(cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_governor)"
echo "sdot_exact: $($B/sdot_exact 2>&1 | tail -1) | SDOT=0: $(CHARSIU_CPU_SDOT=0 $B/sdot_exact 2>&1 | tail -1)"
for s in 0 1; do echo "bench SDOT=$s: $(CHARSIU_CPU_SDOT=$s taskset -c 4 $B/sdot_exact --bench 3072 1024 2000 2>&1 | tail -1)"; done
P=$(head -c 680 ~/kit-even/long.txt)
run() { n=$1; e=$2; shift 2
  env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=0 CHARSIU_NPU3588_CORES=3 $e $B/charsiu_run "$@" > o.txt 2> e.txt
  echo "$r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' o.txt | tr '\n' ' ') T=$(cat /sys/class/thermal/thermal_zone1/temp)"; }
for M in Qwen3-0.6B-Q4_0 Llama-3.2-1B-Instruct-Q4_0-pure Qwen3-1.7B-Q4_0; do echo "## $M"
 for r in 1 2 3 4; do
  run npu CHARSIU_NPU3588_DECODE_CPU=0 ~/r440/$M.gguf -n 64 -t 4 --spec 0 -p "$P"
  run cpu CHARSIU_NPU3588_DECODE_CPU=1 ~/r440/$M.gguf -n 64 -t 4 --spec 0 -p "$P"
  run cpu0 "CHARSIU_NPU3588_DECODE_CPU=1 CHARSIU_CPU_SDOT=0" ~/r440/$M.gguf -n 64 -t 4 --spec 0 -p "$P"
 done
done
echo "## long decode, 0.6B -n 256"
for r in 1 2; do run npu256 CHARSIU_NPU3588_DECODE_CPU=0 ~/r440/Qwen3-0.6B-Q4_0.gguf -n 256 -t 4 --spec 0 -p "$P"; run cpu256 CHARSIU_NPU3588_DECODE_CPU=1 ~/r440/Qwen3-0.6B-Q4_0.gguf -n 256 -t 4 --spec 0 -p "$P"; done
echo R464DONE
