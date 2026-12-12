# r484: decode and prompt cost against context length, RK3576, TaishanPi 3M, no fan

Installed charsiu dev .deb (ef4d571 era, ACLIP tables), Qwen3-0.6B Q8_0 +
step table, int4 A16, 2 cores, governor ondemand (the user's board), 64 greedy
tokens, --spec 0, -c 4400, arms fp32 KV | CHARSIU_KV16=1 interleaved, 2 reps.
The 65 C cool gate timed out on most runs (the board idled at 71-75 C), so
these rows ran hot.

| prompt tok | prompt ms | decode fp32 | decode kv16 |
|---|---|---|---|
| 14 | 283-774 | 30.1-30.3 | 29.6-30.5 |
| 445 | 3070-3085 | 19.1-20.1 | 23.2-24.9 |
| 878 | 5341-5700 | 13.8-14.7 | 19.8-20.2 |
| 1754 | 12271-12519 | 9.3-9.9 | 13.4-13.5 |

- Decode falls faster than on the RK3588 (r483): 33% of the short-context
  rate at 1754 tokens, against 57% there. The half cache gives back +37%.
- Up to 878 tokens the kv16 text equals the fp32 text.
- WARNING: at 1754 tokens the same greedy run gave a DIFFERENT text in rep 2
  than in rep 1, for both arms (fp32 a013338f vs bf15d268, kv16 578ab069 vs
  984e8b75), while 14/445/878 repeat. Same binary, input and boot. Not yet
  explained: candidates are heat (75 C), a nondeterministic CPU reduction at
  long context, or an NPU result. To be bisected before anything here is
  called exact.
- Rep 2 peaks are 400-500 MB higher than rep 1 at the same positions; not
  explained either.
