# r496: the defaults .deb (charsiu dev e96e292) on the RK3576, TaishanPi 3M, no fan

Env as the runner sets it (NPU, QUANT, W4V), tables beside the models.

- Plain decode (--spec 0), 2 reps: 0.6B Q8_0 27.5-27.8 tok/s with the int8 mix
  applied by default (r487: 22.2-22.9 with the mix, 24.5-26.5 without);
  1.7B Q8_0 14.7 (r487 1.7B Q4_0: 12-13). CPU hold and KV16 are on.
- A 1480-token prompt with the fp16 attention fix and no ceiling: 10.1-10.5 s,
  the text repeats; decode at that position 15.7 tok/s (r484: 9.6 at 1754).
- chat_quality on the defaults: 0.6B 30/30, 1.7B 30/30.
- CPU minimums back at 408 MHz after exit.
