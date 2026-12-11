# r474: small CPU stages NEON (wf/cpu-small-stages 4e1579a) against rk3588/llm 8016a54, TaishanPi 4M, no fan, no taskset, --spec 0
mkdir -p ~/r474 && cd ~/r474; P=$(cat ~/r435/p128.txt)
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=0 CHARSIU_NPU3588_CORES=3"
for M in Qwen3-0.6B-Q4_0 Qwen3-1.7B-Q4_0; do echo "## $M"
 for r in 1 2 3 4; do for a in base:kit-r474/base small:kit-r474/small; do n=${a%%:*}; k=${a#*:}
  env $E ~/$k/charsiu_run ~/r440/$M.gguf -n 128 -t 4 --spec 0 -p "$P" > o.txt 2> e.txt
  echo "$r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' o.txt | tr '\n' ' ')"
 done; done
done
for b in base small; do echo "ppl $b $(env $E ~/kit-r474/$b/charsiu_ppl ~/r440/Qwen3-0.6B-Q4_0.gguf ~/kit-even/long.txt -n 64 --batch 2>&1 | grep -oE 'fnv64 [0-9a-f]+|^ppl [0-9.]+' | tr '\n' ' ')"; done
echo R474DONE
