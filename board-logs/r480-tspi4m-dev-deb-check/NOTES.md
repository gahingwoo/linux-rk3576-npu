# r480: the dev .deb on the RK3588, TaishanPi 4M, no fan

ux/integrate bd9690b (charsiu dev) installed with apt. doctor 17 passed (the
only CRITICAL: the default model file was not on the board); charsiu list
gives symlinked models their target's size; context 2048, channel dev.
One-shot "capital of France": NPU 3 cores, 33.3 tok/s, rc 0.

tests/chat_quality.sh (wf/chat-quality be7e9c7) with the installed
/opt/charsiu/charsiu_run, w8a8, 3 cores, 15 prompts greedy + sampled:
- Qwen3-0.6B Q8_0: 30/30 passed, 0 broken, 0 missed, 291 s
- Qwen3-1.7B Q8_0: 30/30 passed, 0 broken, 0 missed, 538 s

serve_check (tools/serve_check.py from the desk): with Qwen3-0.6B, 24/27 (the
three stop/2+2 checks run out of max_tokens inside <think>); with
Llama-3.2-1B Q8_0, 26/27, the one miss "a silent client does not block the
next one past 31 s" at 31.7 s (30.5 s in the Qwen run). A half-closing
client (shutdown(SHUT_WR) after the request) now gets a full 200 reply.

c4ce5d2 (NPU lock), same board: two charsiu started 1.5 s apart; the second
printed the holder's pid, waited, then ran; both texts identical (md5
f1997b4a...), 32.9 and 33.8 tok/s.
