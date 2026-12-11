K=~/kit-attn; mkdir -p ~/r456 && cd ~/r456
for P in p128 long; do
  if [ $P = long ]; then PF=$K/long.txt; PB=680; else PF=~/r435/p128.txt; PB=100000; fi
  for M in Qwen3-0.6B-Q4_0 Llama-3.2-1B-Instruct-Q4_0-pure Qwen3-1.7B-Q4_0; do
    echo "## $P $M"; PFILE=$PF PBYTES=$PB $K/run-prompt-ab.sh ~/r440/$M.gguf 3 c80:CHARSIU_PREFILL_CHUNK=80 c128:CHARSIU_PREFILL_CHUNK=128 c160:CHARSIU_PREFILL_CHUNK=160 c256:CHARSIU_PREFILL_CHUNK=256
    grep -h "capped\|one chunk\|widths\|not a width" pab-c256-1.err pab-c160-1.err | sort -u | head -4
  done
done
echo CHUNKDONE
