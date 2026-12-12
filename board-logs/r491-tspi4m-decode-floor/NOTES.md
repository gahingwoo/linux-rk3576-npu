# r491: RK3588 decode fixed cost, three exact levers and the CPU share under W4, TaishanPi 4M, no fan

wf/r88-floor 75fd198 kit. Qwen3-0.6B and 1.7B Q8_0, W4A8 config as r486,
3 interleaved reps, same boot. Knobs: sub = USER_CLEAN + LEAN_HANDLES,
early = EARLY_DONE (poll the output words instead of the fence), all = all
three; f25 / f45 = all with CHARSIU_NPU3588_CPU_FRAC 0.25 / 0.45 (default 0.35).

Decode tok/s, 128 tokens (reps 1-3):
| model | base | sub | early | all | all-f25 | all-f45 |
|---|---|---|---|---|---|---|
| 0.6B W4 | 44.7-45.0 | 45.3-45.6 | 44.6-44.8 | 45.1-45.6 | 46.8-46.9 | 43.8-44.6 |
| 0.6B w8 | 34.5-34.6 | | | 35.5-35.8 | | |
| 1.7B W4 | 21.2 | | | 20.7-20.9 | | |

- The three fixed-cost levers are worth ~1% on 0.6B W4, ~3% on 0.6B w8 and
  lose ~2% on 1.7B W4: not worth shipping. Every wait ended by the words
  (0 by the fence), so they work; the fixed cost they remove is small.
- The CPU share tuned for w8 is wrong for W4: 0.25 gives +4.3% on 0.6B W4
  (46.9 tok/s), 0.45 loses 2%. 1.7B at 0.25 not measured yet.
- Every arm's text equals r486's; ppl fnv64 equals the desk in all arms.

Decode stage table, 0.6B W4 (22.7 ms a token): qkv 20.5%, gate+up 21.7%,
down 15.4%, o 13.1%, output head 13.1%, attention 12.0%, the rest ~4%.
