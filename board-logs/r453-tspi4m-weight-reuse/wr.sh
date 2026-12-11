K=~/kit-wr; mkdir -p ~/r453 && cd ~/r453
D=/sys/class/devfreq/fdab0000.npu; OLD=$(cat $D/min_freq); cat $D/max_freq > $D/min_freq
echo "module $(lsmod | grep '^rocket' | awk '{print $2}') gov $(cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_governor) npu min $(cat $D/min_freq) cur $(cat $D/cur_freq)"
B() { $K/rk3588_gemm_bench --cores 3 --reps 100 "$@" | grep -E "^bench" | grep -oE "K=[0-9]+|N=[0-9]+|M=[0-9]+|order=[a-z]+|reuse=[a-z]+|reused=[0-9/]+|PASS|FAIL.*|med [0-9]+ min [0-9]+" | tr "\n" " "; echo; }
for shp in "1024 3072" "3072 1024" "1024 2048" "2048 1024"; do set -- $shp
  for rep in 1 2; do
  B --k $1 --n $2 --m 128 --reuse d
  B --k $1 --n $2 --m 36 --reuse d
  for o in "block d" "tile w" "snake dw"; do set -- $1 $2 $o
    B --k $1 --n $2 --m 164 --mblock 128 --order $3 --reuse $4
  done; done
done
echo "cur at end $(cat $D/cur_freq)"; echo $OLD > $D/min_freq
echo WRDONE
