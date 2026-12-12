# r497 (TSPI 4M, RK3588) and r498 (TSPI 3M, RK3576): zoo sweep

charsiu wf/general a440878 (self-calibrating step tables on top of dev
e96e292), installed from the .deb on both boards, no fan. Six models, the
runner's own defaults, two reps of a 128-token completion, then the CPU arm,
then chat_quality greedy (5 prompts).

## What broke

1. RK3588 SmolLM2-1.7B-Instruct Q4_0 (llama arch) in w8a8: every chat reply
   is "controvers controvers ..." (0/5). The same file passes 5/5 on the
   RK3576 int4 path and its CPU completion reads normally. A correctness
   bug in the RK3588 w8a8 path for this model, not yet located.
2. Phi-3.5-mini Q4_0 is OOM-killed on both boards in the NPU path
   (4M: 8 GB, w8a8; 3M: 4 GB, after an 18.5-minute calibration). anon-rss
   at kill is a few MB: the memory is in NPU buffers, which the OOM report
   does not show as RSS. No budget check before staging; the CPU arm runs
   (6.6 / 2.4 tok/s).
   Odd: chat_quality on the 4M passed 5/5 on phi3.5 after the two sweep
   reps had been killed; not explained yet.
3. RK3588 gemma-3-1b Q4_0 runs w8a8 at 1.03x the CPU, llama-3.2-1B at 1.37x;
   the Qwen3 pair runs W4A8 at 2.5x.

## Caveats on the numbers

- The sweep text is a completion that the models copy back, and greedy
  charsiu_run speculates from the prompt: Qwen3-0.6B shows 98-104 tok/s on
  the 4M and 38-41 on the 3M. These are speculation hits on copied text,
  not decode rates; r495/r496 have the plain-loop rates (45.7 and 27.7).
- 3M CPU governors are ondemand and not writable in the sweep, so the 3M
  CPU arm (and "x cpu") is throttled; do not quote the 3M x cpu column.
- Self-calibration times on the 3M: gemma3-1b 297 s, smollm2-1.7b 513 s,
  phi3.5-mini 1111 s (then OOM).
