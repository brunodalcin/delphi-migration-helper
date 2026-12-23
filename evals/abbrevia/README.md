# Abbrevia 3.05: a real library, with and without the server

The other cases in this repository are small and synthetic. This one is a real library of about
28,000 lines from the Delphi 7 era. Its sources are not copied here (MPL 1.1).

**Status: prepared, not run yet.** The rules below were written before the first run.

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

## Known limits

- The original passes 11 of 11 when built as Delphi 7 would. Nobody has shown yet that 22 of 22 can
  be reached in Unicode mode with Free Pascal.
- Later versions of Abbrevia are public, so the model may remember them. This affects both arms.
- Free Pascal is not Delphi. Abbrevia 5.0 is no reference here, because it switches Unicode strings
  off for Free Pascal.
- One obstacle that only Free Pascal has was removed from the start of both arms (`prepare.py`).
