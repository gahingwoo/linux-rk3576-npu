# r477: RK3588 speculation under sampled chat, TaishanPi 4M, no fan

Binary: wf/spec-sample 5f47024 (charsiu_run b7dbdefdad64), on rk3588/llm.
Backend w8a8, 3 cores, taskset 4-7, governor performance (all three policies),
-n 256, 2 interleaved reps a section, same boot. Script r477.sh, log r477.txt.

Arms: plain = no speculation; m = auto + CHARSIU_SPEC_SAMPLE=1 (match rule);
r = auto + residual rule; k5m = 5 drafts + match; auto / k5 = greedy speculation.

## Exactness
Every m, k5m, auto and k5 line hashes equal to its plain line (same seed, same
prompt, same rep): 0 mismatches over 404 lines. The match rule is bit-identical
to plain sampling on the board, as on the desk.

## Speed, mean tok/s, ratio to plain (4 prompts x seeds 7/11/23 x 2 reps)

| Section | Model file | plain | spec |
|---|---|---|---|
| sampled chat (temp 0.7 top_p 0.8) | Qwen3-0.6B Q8_0 | 33.2 | m 34.0 (1.02x), k5m 34.4 (1.04x), r 34.0 |
| sampled chat | Qwen3-0.6B Q4_0 | 33.2 | m 34.5 (1.04x), k5m 35.3 (1.07x), r 35.6 |
| sampled chat | Qwen3-1.7B Q8_0 | 14.5 | m 14.7 (1.01x), k5m 14.0 (0.96x) |
| greedy chat | Qwen3-0.6B Q8_0 | 35.2 | auto 35.4 (1.01x), k5 34.1 (0.97x) |
| greedy chat | Qwen3-0.6B Q4_0 | 35.2 | auto 37.4 (1.06x), k5 39.3 (1.12x) |
| greedy completion (no --chat) | Qwen3-0.6B Q8_0 | 35.3 | auto 51.4 (1.46x), k5 56.6 (1.60x) |
| greedy completion | Qwen3-0.6B Q4_0 | 35.4 | auto 92.7 (2.62x), k5 96.8 (2.73x) |

## Reading
- In a chat turn, sampled or greedy, prompt-lookup speculation gives 0-7%:
  Qwen3's <think> block leaves almost nothing in the context to copy.
- r472's 2.4x (README "the front door speculates") is the completion mode on
  the Q4_0 source file, and that output repeats itself. A greedy completion
  read after the run (same binary, explain prompt, CHARSIU_SPEC=0):
  Q4_0 source ends in "Finally, in three paragraphs, explain in simple terms
  what a neural processing unit is." repeated over and over; the Q8_0 source
  writes three distinct paragraphs. Speculation copies the repetition, so
  the 2.6x measures a degenerate text, not a speedup a user gets.
- On the Q8_0 source, completion mode gives 1.46-1.60x.
- CHARSIU_SPEC_SAMPLE=1 costs nothing measurable and changes no text; it can
  be the default, but it buys 2-4% in chat, not 2x.
