K=~/kit-mmax; mkdir -p ~/r448 && cd ~/r448
echo "module: $(cat /proc/irq/100/smp_affinity_list) $(lsmod | grep '^rocket' | awk '{print $2}')"
cd $K
for M in Qwen3-0.6B-Q4_0 Llama-3.2-1B-Instruct-Q4_0-pure Qwen3-1.7B-Q4_0; do for mm in 128 160 192 256; do
  echo "$M mmax $mm: $(env CHARSIU_NPU3588_MMAX=$mm CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 ./charsiu_ppl ~/r440/$M.gguf long.txt -n 64 --batch 2>&1 | grep -oE "fnv64 [0-9a-f]*|[0-9]+ refused|rows a job [0-9]+" | sort -u | tr "\n" " ")"
done; done
cd ~/r448
for P in long p128; do
  if [ $P = long ]; then PF=$K/long.txt; PB=680; else PF=~/r435/p128.txt; PB=100000; fi
  for M in Qwen3-0.6B-Q4_0 Llama-3.2-1B-Instruct-Q4_0-pure Qwen3-1.7B-Q4_0; do
    echo "## $P"; PFILE=$PF PBYTES=$PB $K/run-prompt-ab.sh ~/r440/$M.gguf 3 m128:CHARSIU_NPU3588_MMAX=128 m160:CHARSIU_NPU3588_MMAX=160 m192:CHARSIU_NPU3588_MMAX=192 m256:CHARSIU_NPU3588_MMAX=256
  done
done
echo MMAXDONE
