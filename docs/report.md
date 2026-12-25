# What we tested, and what we learned

December 2026, with Delphi 13 Community Edition and Free Pascal 3.2.2. Each answer links to a study with its rules, data and scripts.

| Question | Answer |
|---|---|
| Does the server help? | **Probably, but it is not proven.** 54 of 60 migrations work with it and 43 of 60 without, on 20 new programs (p = 0.06 for Haiku, 0.50 for Sonnet). [Study](../evals/replication/README.md) |
| What in it helps? | **Building in Delphi.** With only the tool `build`, 58 of 60 work. The rest of the server added nothing we could measure. [Same study](../evals/replication/README.md) |
| Was there a gain before? | On 10 small programs, Haiku had 58 of 60 with the server and 33 of 60 without (p = 0.004, by program). There, only the server could build in Delphi. [Study](../evals/improvement/README.md) |
| Does it help Claude Sonnet, which is stronger? | **No gain in 100 older runs**, before `build` existed: 47 of 50 work with the server, 46 of 50 without. [Study](../evals/results/README.md) |
| Is it faster? | **No proof.** The 174 against 224 minutes of those runs can be chance (p = 0.32), and newer runs took longer with the server |
| Can Claude migrate a real library? | Sonnet: Abbrevia, PowerPDF and SysTools, yes, but SysTools only after it read Delphi's errors. [Study](../evals/results/README.md) |
| And a smaller model? | **Not a library.** None of Haiku's 9 migrations of Abbrevia works in Delphi 13. [Study](../evals/models/README.md) |
| And a program with screens and a database? | 2 of 2 work with `build`, 0 of 2 without it. All 4 work after one round of Delphi's messages. [Study](../evals/registration/README.md) |
| Does semantic search (RAG) help? | **No.** Words that Claude chooses found 31 of 40 documents, and semantic search 9. [Study](../evals/retrieval/README.md) |

## What surprised us

- **Libraries that everybody thinks are updated are broken.** The current SysTools compiles in Delphi 13, but passes only 6 of our 22
  checks: e-mail attachments and file search do not work. PowerPDF passes 5 of 14, and puts text with `€` or curly quotes in the wrong
  place. With [our patches](../evals/turbopack/README.md) both pass everything. LockBox3 was fine already.
- **Delphi does not warn.** Our first 20 cases build for Win64 with no error and no warning, except one that does not build. None of
  them works.
- **Free Pascal is a good first filter and a bad judge.** Of the 7 Sonnet migrations that failed in Delphi, 6 had passed everything
  there. In the newest study it was all 25 of 25.
- **More tools can be worse.** With the whole server, Haiku tested more in Free Pascal and built less in Delphi, and it lost 6 of 40 migrations.
  With `build` alone it lost 2. That difference can be chance.
- **A warning at the start is not enough.** Haiku corrected the unit it was asked to, and left the same trap in two others that `analyze`
  had named. Since `test` repeats what is left (`risks_left`), it solves that case 20 times of 20, against 10 before and 14 without a server.
- **A strong model needs no list of rules.** Sonnet knows them. What helps is to see its own program run in Delphi.
- **Approval was the weak point in real use.** The Claude desktop app did not show the server's question, so nothing was changed. The
  option `--approval client` leaves the question to the app.

![Each Sonnet run in Delphi 13](charts/sonnet.svg)

## How well `analyze` finds traps

Each set was written before the rules were changed for it, and every trap is proven by running it.

| Set | Traps found before | After | False alarms before | After |
|---|---|---|---|---|
| Held out, by the same author | 3 of 14 | 10 of 14 | 4 of 8 | 3 of 8 |
| First blind set, by another agent | 24 of 36 | 27 of 36 | 9 of 24 | 10 of 24 |
| Second blind set | 36 of 80 | 49 of 80 | 14 of 40 | 9 of 40 |
| Third blind set | 47 of 90 | 58 of 90 | 8 of 50 | 5 of 50 |

After a measurement we open the set and learn from it, so today's rules find nearly all of the older ones. That proves nothing.

## Limits

- **All of it is by Claude.** One Claude model wrote the programs, another solved them, and that may favour Claude. The judges are not
  models: Delphi builds the result, and a hidden test runs it.
- **The programs are made up and small.** The exceptions are four libraries and one registration program.
- **Only Delphi 13 was used,** never Delphi 12, and only in English.
- **Not tested:** the BDE, FireDAC, reports, and third-party components.
- **Isolation depended on instructions.** We searched the logs, and no session had opened the tests or used the internet.

20 of 20 right here does not mean that it is safe to migrate your system without testing it.

## Decisions

| Decision | Why |
|---|---|
| The server gives information and control, and Claude writes the code | Claude already knows how to migrate |
| Search by words, no embeddings | Semantic search did not meet the rule that we wrote first |
| Every change is one commit, after approval | One change can be undone alone |
| `test` never says "passed" while a trap is left that Free Pascal cannot show | It would be a false promise |
| `build` opens the Delphi window | The free Community Edition refuses to build from the command line |
| No packages, only Python | Easy to install and to read |

To repeat the checks, run `python evals/check_all.py`. The [index of the evidence](../evals/README.md) lists every study.
