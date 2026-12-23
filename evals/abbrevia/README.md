# Abbrevia 3.05: a real library, with and without the server

The other cases in this repository are small and synthetic. This one is a real library of about
28,000 lines from the Delphi 7 era. Its sources are not copied here (MPL 1.1).

**Status: pilot done, one run per arm. Both passed 22 of 22, with Free Pascal and with Delphi 13, so
it is a tie.** The rules below were
written and committed before the first run.

## What is compared

Claude Code migrates the same 11 core units in two arms: `without`, with its usual tools, and
`with`, with the same tools plus the MCP server. Same model, same task text, separate folders.
Both arms have Free Pascal.

## How it is judged

`check.py` runs 11 checks for Win32 and 11 for Win64: deflate, zip, passwords, comments, tar and
gzip. Python reads what Abbrevia writes and writes what Abbrevia reads. The arms never see it.

1. **Main measure:** checks passed, out of 22. A run that turns Unicode strings off does not count.
2. **Also recorded:** core units that build, lines changed, files changed outside the core, and
   wrong claims in the final report.
3. **One run per arm shows only whether the task is feasible.** It says nothing about which arm is
   better. For that, at least 3 runs per arm, and a difference larger than the spread inside each arm.
4. A tie, or a loss for the server, is published like any other result.

## Pilot result

![Abbrevia pilot](../../docs/charts/abbrevia.svg)

| | Without the server | With the server |
|---|---|---|
| Hidden checks | 22/22 | 22/22 |
| Core units that build | 22/22 | 22/22 |
| Lines added / deleted | 529 / 461 | 471 / 351 |
| Source files changed | 22 | 12 |
| Files changed outside the core | 1 (`AbZLTyp`) | none |
| Commits | 1 | 15, of which 14 through the server |
| Time | 24 min | 33 min, including any wait for approvals |
| Output tokens | 116,000 | 119,000 |

- **The server did not improve the score.** The checks hit their ceiling in both arms, so they cannot
  tell them apart.
- **What differed is the trail.** With the server there is one reviewable commit per step. Whether
  the smaller diff comes from the server or from chance cannot be known from one run.
- **The model found a trap our analyzer does not know:** both arms replaced `PPointerList`, and both
  reported that its meaning changed in newer Delphi versions.
- **The transcripts were checked:** neither arm read the hidden checks, this repository or the
  internet.
- Claims in the final reports were only spot-checked, so the "wrong claims" measure is still open.

Extra questions asked afterwards (`explore.py`), not part of the score: both arms produce the same
deflate output as the original on 3 sample files, and both write accented names that Python reads
correctly. For a tar name over 100 bytes, where the original wrote a damaged file, the arm without
the server raises an error and the arm with it cuts the name silently.

## Same checks in Delphi 13

`delphi.py` creates projects that build the test program against each copy. They were built in the
IDE of Delphi 13 Community Edition and judged by the same hidden checks.

| Copy | Win32 | Win64 | Warnings, Win32 |
|---|---|---|---|
| Original, not migrated | 6/11 | does not build | 7, all "deprecated" |
| Without the server | 11/11 | 11/11 | 1 |
| With the server | 11/11 | 11/11 | 3 |

- **Both migrations built at the first attempt.** Neither session had access to Delphi.
- **The original builds for Win32 and is broken.** Its zip files hold 2 of the 5 files, while the test
  program ends without an error. All 7 warnings are about functions that moved to another unit; none
  points at the problem. The library may report the failure through an event the program does not use.
- **A likely cause is `PPointerList`.** In Delphi 13 `TPointerList` is a dynamic array, and the original
  uses it for the hash tables of deflate. Both sessions found this trap and avoided it. Our analyzer
  did not know it during the pilot. A rule was added afterwards.
- **Free Pascal and Delphi disagree about the original.** Free Pascal refuses to build it, for reasons
  that include a limit of its own; Delphi builds it for Win32. For the migrated copies they agree.

The migrated sources are not published here.

## Known limits

- The original passes 11 of 11 when built as Delphi 7 would. The pilot showed that 22 of 22 can be
  reached in Unicode mode with Free Pascal.
- Later versions of Abbrevia are public, so the model may remember them. This affects both arms.
- The visual, CLX and COM units were not migrated or tested.
- Abbrevia 5.0 is no reference here, because it switches Unicode strings off for Free Pascal.
- One obstacle that only Free Pascal has was removed from the start of both arms (`prepare.py`).
