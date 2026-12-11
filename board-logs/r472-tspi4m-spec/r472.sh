# r472: RK3588 speculation policy (wf/r88-spec 364b66f, on rk3588/llm 91f9b4c), TaishanPi 4M, no fan
K=~/kit-r472; mkdir -p ~/r472 && cd ~/r472
A="plain:CHARSIU_SPEC=0 k5:CHARSIU_SPEC=5 auto:CHARSIU_SPEC=auto,CHARSIU_SPEC_TOLERATE=0 tol1:CHARSIU_SPEC=auto,CHARSIU_SPEC_TOLERATE=1"
P1="Explain in three paragraphs what a neural processing unit does."
P2="Copy this list exactly, one item a line: apple banana cherry date elderberry fig grape honeydew kiwi lemon mango nectarine orange papaya quince raspberry strawberry tangerine"
P3="Write a short story about a lighthouse keeper who finds a message in a bottle."
P4="Write a Python function that returns the n-th Fibonacci number, with a docstring and three tests."
for P in "$P1" "$P2" "$P3" "$P4"; do echo "## 0.6B $(printf %s "$P" | cut -c1-30)"; PROMPT="$P" $K/run-spec-ab.sh ~/r440/Qwen3-0.6B-Q4_0.gguf 3 $A; done
for P in "$P1" "$P3"; do echo "## 1.7B $(printf %s "$P" | cut -c1-30)"; PROMPT="$P" $K/run-spec-ab.sh ~/r440/Qwen3-1.7B-Q4_0.gguf 2 plain:CHARSIU_SPEC=0 auto:CHARSIU_SPEC=auto,CHARSIU_SPEC_TOLERATE=0 tol1:CHARSIU_SPEC=auto,CHARSIU_SPEC_TOLERATE=1; done
echo "## Llama explain"; PROMPT="$P1" $K/run-spec-ab.sh ~/r440/Llama-3.2-1B-Instruct-Q4_0-pure.gguf 2 plain:CHARSIU_SPEC=0 auto:CHARSIU_SPEC=auto,CHARSIU_SPEC_TOLERATE=0 tol1:CHARSIU_SPEC=auto,CHARSIU_SPEC_TOLERATE=1
echo R472DONE
