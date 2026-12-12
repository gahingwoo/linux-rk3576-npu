# r478: RK3576 ACLIP step table as a default, TaishanPi 3M, no fan

wf/r76-ship 8b268a5 static charsiu_run 77922de6 / charsiu_ppl 5af23966 (kit
built as r476, renumbered). Qwen3-0.6B, A16 int4 group 1024, NO_WCACHE,
148-token prompt, -n 128, 3 interleaved reps, cool gate 65 C. Governor was
ondemand (the user's board), so absolute speeds are low; arms compare within
the run.

Arms: P plain lazy, Q plain eager, R search lazy (r473's arm), T search
eager, U table on the Q4_0 file (new default), V table on the Q8_0 file.

| Arm | staging | prompt 148 tok | decode | text |
|---|---|---|---|---|
| P | 3.97-4.01 s | 528-560 ms | 24.3-24.7 | e1cf7e5a |
| Q | 3.94-3.98 s | 542-543 ms | 24.7-25.6 | e1cf7e5a |
| R | 76.6-78.1 s | 836-842 ms | 23.5-24.3 | 8340a919 |
| T | 70.4-78.6 s | 539-599 ms | 23.6-25.8 | 8340a919 |
| U | 4.01-4.09 s | 541-544 ms | 25.5-25.7 | 8340a919 |
| V | 4.01-4.02 s | 540-541 ms | 24.9-25.3 | c8eaef3b |

- Eager staging removes the search's prompt cost (R 840 ms -> T ~540-600 ms):
  the lazy gaps were the cause, as predicted on the desk.
- The table gives the search's exact codes at plain staging cost: U's text
  equals T's, and U's ppl fnv64 equals T's on all three texts.
- First load with a table spends ~2.9 s (Q4_0) / 5.0 s (Q8_0) on the gguf md5,
  remembered after that (~110-200 ms).
- V peaks at 1021 MB against 736 MB.

ppl (-n 300): Q 81.47 / 136.15 / 65.56; T = U 53.47 / 106.26 / 44.32;
W (Q8_0 plain) 59.45 / 99.90 / 53.26; V (Q8_0 + table) 44.22 / 79.48 / 37.90
(long / long2 / heldout3). Board values equal the desk to the printed digits.

Weight cache under the search: written 70.1 s, read back 2.3 s, same text.

Chat (greedy, read by eye): P loops ("but you are also a helpful assistant"
x30; "the Eiffitin is actually the Eiffitin"). U answers coherently. V answers
coherently and correctly (Paris capital of France, Eiffel Tower, Louvre).
