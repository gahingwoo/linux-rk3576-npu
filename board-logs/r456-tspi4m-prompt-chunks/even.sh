K=~/kit-even; mkdir -p ~/r456/c && cd ~/r456/c
A="new: old:CHARSIU_PREFILL_CHUNK=80,CHARSIU_PREFILL_EVEN=0 g128:CHARSIU_PREFILL_EVEN=0 e96:CHARSIU_PREFILL_CHUNK=96"
for M in Qwen3-0.6B-Q4_0 Llama-3.2-1B-Instruct-Q4_0-pure Qwen3-1.7B-Q4_0; do
  echo "## p128 $M"; PFILE=~/r435/p128.txt PBYTES=100000 $K/run-prompt-ab.sh ~/r440/$M.gguf 3 $A
  grep -h "widths" pab-*-1.err | sort -u
  for PB in 680 1400 2800; do
    echo "## $PB $M"; N=16 PFILE=$K/long.txt PBYTES=$PB $K/run-prompt-ab.sh ~/r440/$M.gguf 2 $A
    grep -h "widths" pab-*-1.err | sort -u
  done
done
echo EVENDONE
