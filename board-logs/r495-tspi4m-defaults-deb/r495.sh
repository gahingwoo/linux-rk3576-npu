# r495: the defaults .deb (wf/w4-default e96e292) on the RK3588, TaishanPi 4M, no fan
# env as the runner sets it on an RK3588 (CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3); W4V left unset so the W4 rule decides
M=/opt/charsiu/models; R=/opt/charsiu/charsiu_run
P="Explain in three paragraphs what a neural processing unit does."
mkdir -p ~/r495 && cd ~/r495
grep . /sys/devices/system/cpu/cpufreq/policy*/scaling_governor | tr '\n' ' '; echo
line() { grep -o 'prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s\|peak [0-9]* MB' $1 | tr '\n' ' '; }
echo "== 1-3: defaults, W4=0, no-table model (3 reps interleaved, -n 128, -t 4)"
for r in 1 2 3; do
 for a in "q06:$M/Qwen3-0.6B-Q8_0.gguf:" "q06w8:$M/Qwen3-0.6B-Q8_0.gguf:CHARSIU_NPU3588_W4=0" "q17:$M/Qwen3-1.7B-Q8_0.gguf:" "llama:$M/Llama-3.2-1B-Instruct-Q8_0.gguf:"; do
  n=${a%%:*}; rest=${a#*:}; f=${rest%%:*}; e=${rest#*:}
  env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 $e $R $f -n 128 -t 4 -p "$P" > o.txt 2> e.txt
  echo "$r $n text $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(line o.txt) | $(grep -h 'rk3588 int' e.txt | head -1 | cut -c1-90) | hold $(grep -ci 'hold' e.txt)"
 done
done
echo "== 4: 1.7B twice (second reads the weight cache)"
for i in 1 2; do env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 $R $M/Qwen3-1.7B-Q8_0.gguf -n 64 -t 4 -p "$P" > o.txt 2> e.txt; echo "cache$i text $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'load [0-9]* ms\|staging [0-9]* ms' o.txt | tr '\n' ' ') $(line o.txt)"; done
echo "== long prompt 2049 tok (defaults vs LATTN=0)"
head -c 8400 ~/kit-lattn/longcat.txt > long.txt
for a in "def:" "nolattn:CHARSIU_NPU3588_LATTN=0"; do n=${a%%:*}; e=${a#*:}; env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 $e $R $M/Qwen3-0.6B-Q8_0.gguf -f long.txt -n 16 -t 4 -c 2304 > o.txt 2> e.txt; echo "$n $(line o.txt)"; done
echo "== cpufreq min after exit"; grep . /sys/devices/system/cpu/cpufreq/policy*/scaling_min_freq | tr '\n' ' '; echo
echo "== chat quality, defaults"
for m in Qwen3-0.6B-Q8_0 Qwen3-1.7B-Q8_0; do CHARSIU_RUN=$R sh ~/kit-w4ab/chat_quality.sh $M/$m.gguf CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 > cq-$m.txt 2>&1; echo "$m $(grep -E '^chat_quality: [0-9]' cq-$m.txt)"; grep -E '^(MISS|FAIL)' cq-$m.txt | cut -c1-120; done
echo "== doctor"; CHARSIU_PLAIN=1 charsiu doctor 2>&1 | grep -iE 'hold|cpufreq|min|VERDICT|FAIL|WARN' | head
echo R495DONE
