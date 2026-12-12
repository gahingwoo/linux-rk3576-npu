# r503 (TSPI 4M, RK3588): Qwen3-4B again, with the dev defaults and the memory budget

Same kit and arms as r499, binary from charsiu wf/general 3778ada (dev
0651312: KV16, FMA, long-prompt NPU attention from 1024 tokens, memory budget;
plus wf/q4b's W4_GROUP_TAIL). W8=1 PPL=0 WIKI=0 CHAT=0: speed only (the ppl
references in the kit are for the old defaults). 3 reps, interleaved.

| | r499 (kit binary, no LATTN) | r503 | open_rknpu2_lm_infer (their table) |
|---|---|---|---|
| W4 decode128 at 512 | 8.10-8.45 | 8.39-8.88 | 10.73 |
| W4 decode128 at 3800 | 5.17-5.46 | 5.07-5.46 | 8.54 |
| W4 prompt 512 | 4338-4389 ms | 4184-4384 ms | 191 tok/s (2681 ms) |
| W4 prompt 3800 | 92.4-102.8 s | 56.7-57.9 s | - |
| w8a8 | OOM-killed | loads; decode 5.97-6.07 at 512, 4.23-4.28 at 3800; prompt 3800 55.6-57.7 s | - |

- w8a8 now loads with the budget's release plan: needs 9543 MB with host
  copies, 6078 MB without, 7301 MB available; CPU share of decode off.
- The 3800-token prompt is 40% faster with long-prompt NPU attention.
  Of its 26 s of attention, 13.5-13.8 s is the CPU softmax (scores 4.2-4.9 s
  on the NPU, values 1.2-1.3 s): the next lever (lattn-lines.txt).
- Decode is unchanged: the gap to open_rknpu2_lm_infer (17-21% at 512,
  36-40% at 3800) is in the decode path, not in this.
