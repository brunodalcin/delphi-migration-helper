# Abbrevia 3.05: a real library, with and without the server

The other cases in this repository are small and synthetic. This one is a real library of about
28,000 lines from the Delphi 7 era. Its sources are not copied here (MPL 1.1).

This page says how a migration is judged and what is broken in the original. The runs are in
[the Sonnet results](../results/README.md) and in [Haiku and Sonnet](../models/README.md).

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
3. **A few runs per arm show only whether the task is feasible.** To say which arm is better takes at least
   3 runs per arm, and a difference larger than the spread inside each arm.
4. A tie, or a loss for the server, is published like any other result.

## Results with Claude Sonnet 5.6

| In Delphi 13, out of 22 | With the server | Without it |
|---|---|---|
| Run 1 | 22, in 14 min | 22, in 38 min |
| Run 2 | 22, in 18 min | 12, in 29 min |

The run with 12 kept `PPointerList` and crashes. All four pass 22 of 22 in Free Pascal.

## The original in Delphi 13

`delphi.py` creates projects that build the test program against each copy. They are built in the
IDE of Delphi 13 Community Edition and judged by the same hidden checks. The original, not migrated, passes
6 of 11 for Win32, with 7 warnings, all "deprecated". It does not build for Win64.

- **The original builds for Win32 and is broken.** Its zip files hold 2 of the 5 files, while the test
  program ends without an error. All 7 warnings are about functions that moved to another unit; none
  points at the problem. The library may report the failure through an event the program does not use.
- **The likely cause is `PPointerList`.** In Delphi 13 `TPointerList` is a dynamic array, and the original uses it for the
  hash tables of deflate. In the Sonnet run that crashed, replacing only that type gave 22 of 22.
- **Free Pascal and Delphi disagree about the original.** Free Pascal refuses to build it, for reasons
  that include a limit of its own; Delphi builds it for Win32.

The migrated sources are not published here.

## Known limits

- The original passes 11 of 11 when built as Delphi 7 would. Sonnet showed that 22 of 22 can be
  reached in Unicode mode, in Free Pascal and in Delphi 13.
- Later versions of Abbrevia are public, so the model may remember them. This affects both arms.
- The visual, CLX and COM units were not migrated or tested.
- Abbrevia 5.0 is no reference here, because it switches Unicode strings off for Free Pascal.
- One obstacle that only Free Pascal has was removed from the start of both arms (`prepare.py`).
