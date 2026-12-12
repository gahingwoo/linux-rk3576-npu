# r481: chat quality on the RK3576 with the ACLIP step tables, TaishanPi 3M, no fan

charsiu dev bd9690b .deb, installed /opt/charsiu/charsiu_run, int4 A16 on
the NPU, step tables from release aclip-1 beside the models.

- Qwen3-0.6B Q8_0 + table: 26/30 passed, 0 broken, 4 missed (allowed 2):
  greedy 15-6 and merci, sampled 2+2 and 15-6 gave no answer inside 128
  tokens. FAIL by the rule; no loop, no gibberish. Without the table the
  same file said Germany's capital is "Bremen" (desk, wf/chat-quality); with
  it, a one-shot answered Berlin.
- Qwen3-1.7B Q4_0 + table: 30/30 passed, 0 broken, 0 missed, 793 s.

A first 1.7B run was invalid: the user's own chat started on the same NPU
during it (two processes, gibberish in the user's chat). That is what the
NPU lock (dev c4ce5d2) now prevents; this 1.7B run is the clean rerun.
