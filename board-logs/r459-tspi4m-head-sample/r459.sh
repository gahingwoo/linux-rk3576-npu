B=~/kit-r459; mkdir -p ~/r459 && cd ~/r459
P=$(cat ~/r435/p128.txt)
echo "boot $(cut -c1-8 /proc/sys/kernel/random/boot_id) gov $(cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_governor) module $(lsmod | grep '^rocket' | awk '{print $2}')"
run() { # name bin extra-env... ; then -- charsiu args
  n=$1; bin=$2; shift 2; envs=""; while [ "$1" != "--" ]; do envs="$envs $1"; shift; done; shift
  env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=0 CHARSIU_NPU3588_CORES=3 $envs $B/$bin "$@" > o.txt 2> e.txt
  echo "$r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' o.txt | tr '\n' ' ') $(grep -c 'failed\|refused to the CPU, [1-9]' e.txt)"
}
for M in Qwen3-0.6B-Q4_0 Qwen3-1.7B-Q4_0; do
  echo "## greedy $M -n 128"
  for r in 1 2 3; do
    run base base/charsiu_run -- ~/r440/$M.gguf -n 128 -t 4 --spec 0 -p "$P"
    run head head/charsiu_run -- ~/r440/$M.gguf -n 128 -t 4 --spec 0 -p "$P"
    run head-nofuse head/charsiu_run CHARSIU_NPU3588_FUSE_DEQ=0 -- ~/r440/$M.gguf -n 128 -t 4 --spec 0 -p "$P"
  done
  echo "## sampled $M temp 0.7 seed 7 -n 128"
  for r in 1 2 3; do
    run base-s base/charsiu_run -- ~/r440/$M.gguf -n 128 -t 4 --spec 0 --temp 0.7 --seed 7 -p "$P"
    run head-s head/charsiu_run -- ~/r440/$M.gguf -n 128 -t 4 --spec 0 --temp 0.7 --seed 7 -p "$P"
  done
done
echo "## ppl hashes 0.6B long -n 64 --batch"
echo R459DONE
