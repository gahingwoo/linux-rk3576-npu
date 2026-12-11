K=~/kit-attn; mkdir -p ~/r456/b && cd ~/r456/b
for PB in 1400 2800; do
  for M in Qwen3-0.6B-Q4_0 Qwen3-1.7B-Q4_0; do
    echo "## $PB $M"; N=16 PFILE=$K/long.txt PBYTES=$PB $K/run-prompt-ab.sh ~/r440/$M.gguf 2 c80:CHARSIU_PREFILL_CHUNK=80 c96:CHARSIU_PREFILL_CHUNK=96 c128:CHARSIU_PREFILL_CHUNK=128 c160:CHARSIU_PREFILL_CHUNK=160
    grep -h "widths" pab-c*-1.err | sort -u | head -4
  done
done
echo CHUNK2DONE
