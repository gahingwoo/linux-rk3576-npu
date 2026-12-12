# r496: the defaults .deb (wf/w4-default e96e292) on the RK3576, TaishanPi 3M, no fan
# env as the runner sets it on an RK3576 (CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1)
M=$HOME/.charsiu/models; R=/opt/charsiu/charsiu_run; E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1"
P="Explain in three paragraphs what a neural processing unit does."
mkdir -p ~/r496 && cd ~/r496
cool() { w=0; while [ $(cat /sys/class/thermal/thermal_zone1/temp) -gt 65000 ] && [ $w -lt 240 ]; do sleep 5; w=$((w+5)); done; }
line() { grep -o 'prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s\|peak [0-9]* MB' $1 | tr '\n' ' '; }
echo "== decode, --spec 0, -n 128, 2 reps"
for r in 1 2; do for m in Qwen3-0.6B-Q8_0 Qwen3-1.7B-Q8_0; do cool; env $E $R $M/$m.gguf -n 128 -t 4 --spec 0 -p "$P" > o.txt 2> e.txt; echo "$r $m text $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(line o.txt) | $(grep -ci 'int8 layers\|INT8_LAYERS\|mix' e.txt) mixlines"; done; done
echo "== long prompt ~1750 tok, repeat x2 (attention fix, no ceiling)"
awk -v w=1300 'BEGIN{RS="[ \t\n]+"} {a[n++]=$0} END{for(i=0;i<w;i++) printf "%s ", a[i%n]; print ""}' ~/charsiu-longctx-kit/corpus.txt > long.txt
for r in 1 2; do cool; env $E $R $M/Qwen3-0.6B-Q8_0.gguf -f long.txt -n 32 -t 4 -c 2400 --spec 0 > o.txt 2> e.txt; echo "long$r text $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(line o.txt)"; done
echo "== cpufreq min after exit"; grep . /sys/devices/system/cpu/cpufreq/policy*/scaling_min_freq | tr '\n' ' '; echo
echo "== chat quality, defaults"
for m in Qwen3-0.6B-Q8_0 Qwen3-1.7B-Q8_0; do CHARSIU_RUN=$R sh ~/r481/chat_quality.sh $M/$m.gguf $E > cq-$m.txt 2>&1; echo "$m $(grep -E '^chat_quality: [0-9]' cq-$m.txt)"; grep -E '^(MISS|FAIL)' cq-$m.txt | cut -c1-120; done
echo R496DONE
