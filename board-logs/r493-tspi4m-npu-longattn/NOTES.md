# r493: RK3588 long-prompt attention on the NPU, TaishanPi 4M, no fan

wf/npu-longattn 3bf438a kit (CHARSIU_NPU3588_LATTN), Qwen3-0.6B Q4_0 file,
w8a8, 3 cores, 3 interleaved reps per length, same boot. Arms: cpu (off),
npu (threshold 0, QK 1), npu1k (threshold 1024), q3 (QK 3), nopipe.

Prompt ms (reps 1-3):
| tokens | cpu | npu | npu1k | q3 |
|---|---|---|---|---|
| 512 | 1109-1127 | 1036-1058 | 1116-1130 (off below 1024) | 1180-1197 |
| 1023 | 3206-3233 | 2422-2466 | 2831-2874 | 2713-2732 |
| 2049 | 10557-10827 | 6155-6386 | 7023-7152 | 6839-6875 |
| 3407 | 26206-27429 | 12613-12779 | 13023-13091 | 13740-13806 |
nopipe at 2049/3407: 6553-6632 / 13948-14054 (the pipe is worth 6-9%).

- 2049 tokens 1.7x faster, 3407 tokens 2.1x. 0 refused layer calls anywhere.
- Every arm's text repeats in all three reps (deterministic on silicon, unlike
  the RK3576 fp16 attention past 512 in r492).
- Stage table at 2049: attention 4.02 ms a row (77%) -> 1.82 ms (61%); the
  CPU softmax is now the largest part of the arm (1.6 s of 6.2 at 2049,
  4.1 s of 12.7 at 3407).

ppl (longcat, --batch, chunk 128): 2048 positions cpu 32.4912, npu 33.1196
(+1.9%), q3 33.3529, npu1k 32.4940 (+0.01%); 3407 positions cpu 28.1085, npu
28.7380 (+2.2%), q3 28.8235, npu1k 28.2026 (+0.3%).

chat_quality: cpu PASS, npu with threshold 0 (every chat prompt takes the
arm) PASS.
