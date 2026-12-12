# r495: the defaults .deb (charsiu dev e96e292) on the RK3588, TaishanPi 4M, no fan

Installed with apt; ACLIP tables beside the zoo files. Env as the runner sets
it (NPU on, QUANT, 3 cores); W4 left to the rule. A first attempt called
charsiu_run with CHARSIU_NPU=1 alone and ran on the CPU (30 tok/s, no W4
line); it was stopped and rerun.

- Selection: Qwen3-0.6B and 1.7B Q8_0 print "rk3588 int4 weights (W4A8) with
  the step table"; CHARSIU_NPU3588_W4=0 prints w8a8; Llama-3.2-1B (no table)
  stays w8a8 and says why. The CPU hold engages; the minimums read 408 MHz
  after exit.
- Plain decode (--spec 0, spec0.txt), 2 reps: 0.6B W4 45.6-45.8 tok/s vs w8a8
  35.3; 1.7B W4 23.0 vs w8a8 14.9 (r486 W4 at the 0.35 share: 44.8 / 21.3).
- With the default speculation on a completion prompt: 0.6B 80.6, 1.7B 54.4
  tok/s (repetitive completion text, not comparable).
- 1.7B twice in a row: identical text (weight cache path).
- 2049-token prompt: 6.5 s default (NPU attention from 1024) vs 9.2 s with
  CHARSIU_NPU3588_LATTN=0.
- chat_quality on the defaults: 0.6B 29/30, 1.7B 30/30.
- doctor: 22 passed, nothing critical (one INFO: NPU min_freq left at max by
  a killed run; released by hand).
