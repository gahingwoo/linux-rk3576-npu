# r499 (TSPI 4M, RK3588): Qwen3-4B Q8_0 against open_rknpu2_lm_infer

Kit binaries from charsiu wf/q4b 81eed49 (W4_GROUP_TAIL, before the long
prompt NPU attention of dev e96e292 was merged into it), arms interleaved,
3 reps, --spec 0, --ignore-eos, -c 4096, governors performance, NPU 1 GHz.

## We lose on speed

| | vendor (their table) | open_rknpu2_lm_infer (their table) | charsiu W4A8 (r499) | desk prediction |
|---|---|---|---|---|
| decode128 at 512 | 5.77 | 10.73 | 8.10 / 8.22 / 8.45 | 8.9 |
| decode128 at 3800 | 2.31 | 8.54 | 5.17 / 5.27 / 5.46 | 6.4 |
| pp512 (tok/s) | 105 | 191 | 117-118 (4338-4389 ms) | 110 |
| WikiText-2 ppl, 32 x 512 | 12.87 | 12.59 | 12.6542 | 12.6542 |

The two other columns are their published numbers, not arms on this board.
charsiu decode is 21-24% behind theirs at 512 and 36-39% at 3800, the prompt
1.6x behind; ahead of the vendor everywhere. The 3800-token prompt took
92-103 s (about 40 tok/s): this kit binary has no RK3588 long-prompt NPU
attention, which dev has had since e96e292 (r493: 3407 tokens 26.5 -> 12.7 s
on 0.6B); not re-measured with it.

## Exactness and chat

- W4 ppl logits hashes MATCH the desk on all three (token loop, batch,
  wiki 32 windows): 14f0c5accdcd58f0, 14f0c5accdcd58f0, c3b48a4b23a1da7d.
- chat_quality W4: 29/30, 0 broken, 1 MISS.
- Smoke: 252 int4 tensors packed, 0 left on the CPU (the short last group
  of K=2560/9728 works on silicon).

## The w8a8 arm was OOM-killed

Every w8 run printed no text (hash e3b0c4... = empty) and ended "Killed",
with 7.2 GB available at the start: the kit's estimate (6000 MB) did not
know that the NPU path keeps a host copy of every staged weight beside the
device copy. That double copy is what wf/membudget found and budgets for
(r501); the w8 arm needs a rerun with that binary.
