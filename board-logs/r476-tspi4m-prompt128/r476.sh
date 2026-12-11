# r476: RK3588 one-chunk prompts (~128 tokens): CHARSIU_NPU3588_SIZED and CHARSIU_PREFILL_PIPE_ONE,
# wf/r88-prompt128 (both knobs default off, so every arm is the same binary), TaishanPi 4M, no fan, no taskset, --spec 0
# Kit: ~/kit-r476 = charsiu_run + charsiu_ppl built from wf/r88-prompt128, long.txt from ~/kit-even.
# Desk: cd ~/Desktop/charsiu-wf/r88-prompt128 (c644ff6) && make build/charsiu_run build/charsiu_ppl; scp -O both to the board ~/kit-r476/, cp ~/kit-even/long.txt there.
# Desk oracle (charsiu_ppl_r88sim, every arm): -n 128 CHUNK=128 fnv64 7686f861a88c25c8; -n 164 default chunks a23d90d11e101a9d.
K=~/kit-r476; mkdir -p ~/r476 && cd ~/r476
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=0 CHARSIU_NPU3588_CORES=3"
A="base: sized:CHARSIU_NPU3588_SIZED=1 one:CHARSIU_PREFILL_PIPE_ONE=96 both:CHARSIU_NPU3588_SIZED=1,CHARSIU_PREFILL_PIPE_ONE=96"
run() { # MODEL LABEL PROMPT
 echo "## $1 $2"
 for r in 1 2 3 4; do for a in $A; do n=${a%%:*}; v=$(echo "${a#*:}" | tr ',' ' ')
  env $E $v $K/charsiu_run ~/r440/$1.gguf -n 128 -t 4 --spec 0 -p "$3" > o.txt 2> e-$n-$r.txt
  echo "$r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' o.txt | tr '\n' ' ')"
 done; done
}
M=Qwen3-0.6B-Q4_0
run $M pb500 "$(head -c 500 $K/long.txt)"
run $M pb540 "$(head -c 540 $K/long.txt)"
run $M p164 "$(cat ~/r435/p128.txt)"
run Llama-3.2-1B-Instruct-Q4_0-pure pb540 "$(head -c 540 $K/long.txt)"
run Qwen3-1.7B-Q4_0 pb540 "$(head -c 540 $K/long.txt)"
# exactness on the board: the logits hash, every arm, one chunk of 128 and the default chunks at 164
for a in $A; do n=${a%%:*}; v=$(echo "${a#*:}" | tr ',' ' ')
 for N in 128 164; do C=; [ $N = 128 ] && C=CHARSIU_PREFILL_CHUNK=128
  echo "ppl $n n=$N $(env $E $v $C $K/charsiu_ppl ~/r440/$M.gguf $K/long.txt -n $N --batch 2>&1 | grep -oE 'fnv64 [0-9a-f]+|^ppl [0-9.]+' | tr '\n' ' ')"
 done
done
echo R476DONE
