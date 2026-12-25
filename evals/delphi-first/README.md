# Delphi first: does the server improve when it stops sending Claude to Free Pascal?

**No results yet.** These rules were committed and pushed before the new server and the new programs existed.

## Why

In the [last study](../replication/README.md) the whole server did no better than its tool `build` alone. We read the sessions that failed:

- With all the tools, Haiku tested in Free Pascal and built in Delphi only at the end.
- It called `analyze` about twice for each migration. So it saw the list of lines, but almost never the text on how to correct them.
- `analyze` had no warning at all for many of the planted problems, for example those about `TList.Count` in Win64.

## What changes in the server

1. With Delphi installed, the AI gets `build` and not `test`. Without Delphi, it gets `test` and not `build`.
2. The first `analyze` already shows the code of each line and how to correct it, when they are not too many.
3. New warnings, learned from programs 01 to 30, which are open now.

## Test

- **Programs:** 16 new ones, `31` to `46` in `evals/blind`, by two agents that may not open the server, its tests or any result. Each has
  1,000 to 1,800 lines and is proven in Delphi 13, as before.
- **Arms:** no server (`without`), only its tool `build` (`delphi`), the server in `main` at `92fb576` (`old`), and the new one (`new`).
- **Runs:** Claude Haiku 5.5, 2 rounds: 128 migrations. Not Sonnet, because it solved 20 of 20 with either server, so it cannot show a gain.
- **Works** means that the hidden test passes in Delphi 13, in Win32 and Win64. The unit is the program, with the sign-flip
  permutation of `python evals/improvement/compare.py programs`, two-sided.

| Question | Rule |
|---|---|
| **Main:** is the new server better than none? | p < 0.05 |
| **Second:** is it better than the old server? | p < 0.05, and only counted if the main question is a yes |
| **Third:** is it better than `build` alone? | p < 0.05, and only counted if the second is a yes. If not, we repeat that the rest of the server has no proven value |
| **Warnings:** in how many units with a planted problem does `analyze` say something, old and new? | McNemar, p < 0.05, and the share of the other units with a warning is published next to it |

The questions are asked in this order, so no correction for several tests is needed.

**The new server goes to `main`** when it solves at least as many migrations as the old one, and all checks and a separate code review pass.
If it solves fewer, `main` keeps the old server and only this page is added.

## For all

1. The server is frozen in a commit before the first migration, and each measure runs once.
   **Frozen at `1e0c102`,** after a separate code review with one blocking finding, which was corrected.
2. A run is repeated only after a usage, network or machine error.
3. A wrong test is corrected for every arm, and the correction is listed here.
4. Everything is published, whatever the result.
