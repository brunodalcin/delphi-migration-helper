# Every project, migrated by Claude Sonnet 5.6

The first studies here used Claude Opus. This one repeats every migration with a smaller model, Claude Sonnet
5.6 at medium effort, with one harness: [`evals/harness.py`](../harness.py).

These rules were written before the first run that counts.

## What is migrated

| Project | Starts from | Judged by | In Delphi 13 |
|---|---|---|---|
| 20 small cases | Old code | One hidden test per case, Win32 and Win64 | same test |
| Abbrevia 3.05 | Old code, 11 core units | 22 hidden checks: files exchanged with Python | same checks |
| PowerPDF | Current version, which builds and misplaces text | 28 hidden checks on the PDF files | same checks |
| SysTools | Current version, which builds and breaks e-mail | 44 hidden checks against Python | same checks |
| LockBox3 | Current version, which is healthy | 32 checks that must stay green | 40 checks |
| Mercadinho | Old code with screens | 2 file checks | 24 scenarios on real screens |

## Rules

1. Two arms, `with` and `without` the MCP server. Same prompt, tools and permissions. The prompt does not
   mention the server. Each run has its own folder and never sees the checks, the solutions or our patches.
2. **"Sonnet can migrate this project" means:** at least one run passes every check in Delphi 13, for Win32 and
   Win64. The number of runs that did not make it is shown next to it.
3. A run that turns Unicode strings off fails. Runs are only repeated after a usage or network error.
4. If a check turns out to be wrong, it is corrected for all runs and written down here.
5. Both arms are published. With few runs per project, a difference between them is not evidence.
6. PowerPDF and SysTools start from a copy with small mechanical changes, so that Free Pascal can build it, and
   the model also gets the Delphi 7 version. Both starting points keep their known scores: 10/28 and 11/44.

### Added after the first Delphi build, before any second chance

Delphi 13 refused some migrations that pass every check in Free Pascal. Rule 2 stands, and those runs count as
failed. A person would now paste the message into Claude, so we measure that too:

7. **Second chance.** Each run that Delphi refuses goes once to a new Sonnet session, in the same arm. It gets the
   same task, its own code and the compiler messages, word for word. It does not get our opinion or the checks.
8. The first score and the score after the second chance are always shown apart. There is no third chance.

## Results, 24 December 2026

![Every run in Delphi 13](../../docs/charts/sonnet.svg)

Two rounds, two arms, 25 tasks: 100 runs. `freepascal.json` and `delphi13.json` hold every check.

| | With the server | Without it |
|---|---|---|
| Pass everything in Free Pascal | 49 of 50 | 50 of 50 |
| Pass everything in Delphi 13, first build | 47 of 50 | 46 of 50 |
| Cost at list price | $31.27 | $31.00 |

By rule 2, Sonnet can migrate all six projects. SysTools only gets there with the second chance: **0 of 4 runs
built at first**, so by the original rule alone the count is five of six.

What went wrong in the 7 runs that failed:

| Run | In Delphi 13 | Why |
|---|---|---|
| SysTools, all 4 | Does not build | Sonnet brought back two `Upcase` routines that the Delphi 7 version had. Delphi 13 cannot choose between them and its own. Free Pascal can. |
| Case 05, without, round 1 | Does not build | `StrPLCopy` exists in two units, and the call is ambiguous. |
| Abbrevia, without, round 2 | 12 of 22, with a crash | It kept `PPointerList`, a list type that changed in Delphi XE2. Free Pascal shows nothing. With only that type replaced, the same code passes 22 of 22. |
| PowerPDF, with, round 2 | 20 of 28 | It converts text with the code page of Windows, so Japanese and Chinese turn into `?` on a Western Windows. It also fails in Free Pascal. |

Both runs of Abbrevia with the server removed `PPointerList`, and 1 of 2 without it did. The server names that
type in its warnings. Two runs per arm are not evidence of a difference.

### Second chance

All 5 runs that Delphi had refused then built and passed every check, for Win32 and Win64
(`delphi13-second-chance.json`). That makes 98 of 100 runs. The other 2 built at once with wrong results, so they
had no error message to work with and got no second chance.

| Run | Time | Cost | Checks |
|---|---|---|---|
| SysTools, with, round 1 | 6 min | $0.73 | 44 of 44 |
| SysTools, with, round 2 | 3 min | $0.51 | 44 of 44 |
| SysTools, without, round 1 | 50 min | $4.95 | 44 of 44 |
| SysTools, without, round 2 | 90 min, stopped by the limit | not reported | 44 of 44 |
| Case 05, without, round 1 | 2 min | $0.22 | 2 of 2 |

The two long sessions compared the whole library with the Delphi 7 version again. Both sessions with the server
stopped much sooner. With two runs each, we cannot say the server is the reason.

### Why not an even smaller model?

We also built the nine Abbrevia migrations that Claude Haiku 5.5 did [earlier](../models/README.md). In Free Pascal
all nine pass 22 of 22. In Delphi 13 **none** does: eight do not build for at least one target, and the ninth
builds for both and passes 12 of 22. The new server did not change that. Sonnet passed at once in 3 of 4 runs.
Details in `haiku-abbrevia-delphi13.json`.

### Fair warnings

- In SysTools, our copy for Free Pascal writes `UpCase(C)` where the current library has `C.ToUpper`. Two of the
  ambiguous calls come from there. Sonnet's own routines make them ambiguous.
- We gave the second chance only the `E2251` and `W1000` lines. We left out the last line, which names our test program.
- No run reached the hidden checks, our patches, other runs or the internet. One command was refused in 100 runs.
- `apply`, the tool that commits each step, was used in 38 of the 50 runs with the server.
