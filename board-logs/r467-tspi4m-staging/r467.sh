# r467: wf/r88-load (bc75a04) staging against the r465 build, TaishanPi 4M, no fan
mkdir -p ~/r467 && cd ~/r467; P=$(cat ~/r435/p128.txt)
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=0 CHARSIU_NPU3588_CORES=3 CHARSIU_PREFILL_PIPE=0"
for M in Qwen3-0.6B-Q4_0 Llama-3.2-1B-Instruct-Q4_0-pure Qwen3-1.7B-Q4_0; do echo "## $M"
 for r in 1 2 3; do for a in base:kit-r465 load:kit-r467; do n=${a%%:*}; k=${a#*:}
  env $E ~/$k/charsiu_run ~/r440/$M.gguf -n 32 -t 4 --spec 0 -p "$P" > o.txt 2> e.txt
  echo "$r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'load [0-9]* ms\|staging [0-9]* ms\|prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s\|peak [0-9]* MB' o.txt | tr '\n' ' ')"
 done; done
done; echo R467DONE
