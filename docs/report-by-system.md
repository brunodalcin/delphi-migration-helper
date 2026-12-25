# Report by system: Claude Sonnet with and without the MCP

24 December 2026. Model: Claude Sonnet 5.6, medium effort. Each system was migrated 4 times, 2 with the
MCP server and 2 without it, and checked in Delphi 13, in Win32 and Win64.

**These runs used an older version of the server,** without `build`. The [newer study](../evals/improvement/README.md) has more runs per
case, a smaller model and the current version: 58 of 60 migrations work in Delphi 13, against 33 of 60 without a server.

## Overall result

| | With the MCP | Without the MCP |
|---|---|---|
| Runs that passed everything at the first build | 47 of 50 | 46 of 50 |
| After reading Delphi's error (second chance) | 49 of 50 | 49 of 50 |
| Total time of the 50 runs, without the second chance | 174 min | 224 min |
| Cost at list price, without the second chance | $31.27 | $31.00 |

- **Success and cost were practically the same.** The MCP did not make Sonnet get more right.
- **The 174 against 224 minutes do not prove that the MCP saves time.** Abbrevia and LockBox3 make up almost all the
  difference. Compared task by task, chance alone gives one this large about 1 time in 3 (p = 0.32).
- **Sonnet managed to migrate all six,** with and without the MCP. SysTools only passed on the second chance.

The 50 runs on each side are 20 small cases and 5 systems, 2 times each.

## System by system

Tests that pass in Delphi 13. Each cell shows the two runs.

| System | Not migrated | With the MCP | Without the MCP |
|---|---|---|---|
| 20 small cases | 5 of 40 | 40 and 40 of 40 | **38** and 40 of 40 |
| Abbrevia 3.05 | 6 of 22 | 22 and 22 of 22 | 22 and **12** of 22 |
| PowerPDF | 10 of 28 | 28 and **20** of 28 | 28 and 28 of 28 |
| SysTools, first build | 10 of 44 | **does not compile**, 2 times | **does not compile**, 2 times |
| SysTools, second chance | | 44 and 44 of 44 | 44 and 44 of 44 |
| LockBox3 (already worked) | 40 of 40 | 40 and 40 of 40 | 40 and 40 of 40 |
| Mercadinho, the demo shop (with screens) | 3 of 24 | 24 and 24 of 24 | 24 and 24 of 24 |

## How long it took

![Sonnet's time with and without the MCP](charts/time.svg)

| System | With the MCP | Without the MCP | Average cost with | Average cost without |
|---|---|---|---|---|
| 20 small cases, average per case | 1.0 min | 1.1 min | $0.12 | $0.11 |
| Abbrevia 3.05 | 14 and 18 min | 38 and 29 min | $3.59 | $4.68 |
| PowerPDF | 5 and 10 min | 6 and 8 min | $1.28 | $1.34 |
| SysTools | 24 and 27 min | 23 and 20 min | $4.94 | $4.28 |
| LockBox3 | 9 and 21 min | 9 and 41 min | $2.75 | $2.54 |
| Mercadinho | 3 and 3 min | 4 and 3 min | $0.59 | $0.56 |

This is the time until Sonnet finished, using only Free Pascal. It does not include the build in Delphi. Several runs
ran at the same time on the same machine, so the minutes are for comparison, not an exact measure.

**Second chance for SysTools:** 6 and 3 minutes with the MCP, against 50 and 90 minutes without it. The 90-minute one was
stopped by the time limit. All of them passed 44 of 44.

## What happened in each one

### 20 small cases
One trap per case: pointers truncated in 64 bits and files written in the wrong format.
- **With the MCP:** everything right in both rounds.
- **Without the MCP:** one case did not compile in Delphi, because of an ambiguous call to `StrPLCopy`. With the error
  message, it was solved in 2 minutes.

### Abbrevia 3.05
A zip library from the Delphi 7 era. Not migrated, it does not compile in Win64 and loses files in Win32.
- **With the MCP:** both runs passed and replaced `PPointerList`, a list type that changed in Delphi.
- **Without the MCP:** one passed. The other kept `PPointerList` and crashes with an access violation.
- **This is the result most favourable to the MCP:** the server warns about this type, and these runs took half the time. An
  earlier test, with one run on each side, pointed the same way: 12 minutes with and 21 without. These are too few runs to
  prove a gain.

### PowerPDF
A PDF library that already compiles in the new Delphi, but gets the text width wrong and loses Japanese.
- **With the MCP:** one passed. The other only writes Japanese and Chinese correctly on a Windows configured for that.
- **Without the MCP:** both passed. Here the MCP was worse.

### SysTools
A utility library. The current version compiles, but e-mail attachments and text search do not work.
- **With and without the MCP:** none compiled at first. Sonnet brought back two old `Upcase` routines, which
  Delphi 13 confuses with its own. Free Pascal does not show this error, and the MCP of the time did not warn either.
- **With Delphi's message,** all four passed everything.

### LockBox3
Cryptography. It already worked: the test was to see whether Sonnet would break something.
- **With and without the MCP:** nothing was broken. The time varied a lot on both sides.

### Mercadinho
A small shop with login, list and sale, written for this repository. Not migrated, nobody can log in.
- **With and without the MCP:** login, list, search and sale work in all runs.

## Why some failed, and what changed in the MCP

| Runs | Cause | Does Free Pascal show it? | Warning in the MCP |
|---|---|---|---|
| SysTools, 4 | Its own `UpCase`, identical to Delphi's | No | New: `system-overload` |
| Case 05, 1 | `StrPLCopy` exists in `SysUtils` and in `AnsiStrings` | No | New: `two-units` |
| Abbrevia, 1 | The `PPointerList` type changed in Delphi | No | Already existed: `list-type` |
| PowerPDF, 1 | Japanese text converted with the Windows setting | Yes, with a test in Japanese | New: `one-codepage` |

**Testing only in Free Pascal is not enough:** 6 of the 7 failures passed everything there. But `test` now looks for these
errors in the code, without opening Delphi, and does not answer "passed" while one of the three that Free Pascal does not
show remains.

We ran the warnings on the 100 saved migrations: **they point to the 7 that failed and to none of the 93 that passed.** The
rules were written after we saw these errors, so others may still escape. The results in this report are from
before the change, and no migration was repeated with it.

**Delphi now builds without anybody clicking.** The command `python evals/delphi_build.py FOLDER` opens the IDE, builds
everything, saves the errors and closes. We repeated 4 of the migrations above with it, 2 good ones and 2 that did not
compile, and the results were the same as those published. So Free Pascal serves for daily work, and Delphi confirms at the
end.

## What about a smaller model?

Claude Haiku 5.5 costs about a tenth of Sonnet in the small cases, but is not suitable for the larger systems.

| Test with Haiku | With the MCP | Without the MCP |
|---|---|---|
| 10 hard cases, 3 rounds | 29 of 30, 1.5 min per case | 28 of 30, 1.6 min per case |
| Menu case, 20 runs | **20 of 20**, 1.8 min | 14 of 20, 1.6 min |
| Abbrevia in Delphi 13 | 0 of 6 | 0 of 3 |

The rows of the cases use the current version of the server and were checked only in Free Pascal. In Abbrevia, 3 of the 6
runs with the MCP used the previous version.

**In this study, the menu case is the only gain in success.** The MCP warns when the same error remains in another unit.
The warning was created after we saw Haiku fail there, so it does not prove a general advantage.

## Is the MCP worth using?

- **To get more right with Haiku, in small programs:** yes. With the current version 58 of 60 migrations work in Delphi 13,
  and without a server 33 of 60. The rules and the hidden tests were fixed before the runs. See the [study](../evals/improvement/README.md).
- **To get more right with Sonnet:** there is no proof. It already passes almost everything alone, and the current version
  was not measured with it.
- **To go faster:** no proof. In the newer study the runs with the server took about a minute longer.
- **To follow and undo changes:** yes, when `apply` is used, because each change becomes a commit.
  Sonnet used it in 38 of the 50 runs, and in none of PowerPDF or SysTools.
- **In any case, build and test in Delphi.** Claude can now do it with `build`. Of the 7 runs that failed there, 6 had passed everything in
  Free Pascal.

## Where the numbers come from

- Success: [`delphi13.json`](../evals/results/delphi13.json) and
  [`delphi13-second-chance.json`](../evals/results/delphi13-second-chance.json).
- Time and cost: [`freepascal.json`](../evals/results/freepascal.json). Those of the second chance are in
  [evals/results](../evals/results/README.md).
- Haiku: [evals/models](../evals/models/README.md).

The first tests, with Claude Opus 5.6, were removed. It got everything right with and without the MCP, so it did not help
to compare. The data remains in the Git history. Semantic search and the other studies are in the
[full report](report.md).
