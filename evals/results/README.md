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
