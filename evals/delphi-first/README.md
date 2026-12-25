# Delphi first: does the server improve when it stops sending Claude to Free Pascal?

The [rules](#why) were committed and pushed before the new server and the new programs existed.

## Results, 25 December 2026

**The new server solved the most, but no question is proven.** The gaps are small, and Haiku without a server did better than before.

| Haiku, 16 programs, 2 rounds | No server | Only `build` | Old server | New server |
|---|---|---|---|---|
| Work in Delphi 13 | 26 of 32 | 30 of 32 | 29 of 32 | **31 of 32** |
| List price for each migration | $0.14 | $0.18 | $0.19 | $0.36 |

| Question | Programs better / worse / equal | p | Verdict |
|---|---|---|---|
| **Main:** new server against none | 3 / 1 / 12 | 0.25 | Not proven |
| **Second:** against the old server | 2 / 0 / 14 | 0.50 | Not counted, because the main question is not a yes |
| **Third:** against `build` alone | 2 / 1 / 13 | 1 | Not counted. **The rest of the server still has no proven value** |
| **Warnings:** units with a problem | 3 gained, 0 lost | 0.25 | Not proven: 63 of 79 units, before 60. Other units with a warning: 4 of 121, as before |

- **The new server goes to `main`:** it solved 31 and the old one 29. That is the rule below, and it is not a proof that it is better.
- **What did change is how Haiku works.** It called `build` 171 times, with the old server 67 times and `test` 147 times.
- **It costs almost twice as much** as the old server, by list price.
- **The new warnings learned the old programs, not the next ones.** On programs 01 to 30 they went from 74 to 95 of 99 units. On new
  programs the gain was 3 of 79.
- **Some traps exist only in Delphi.** Three of the six failures without a server pass everything in Free Pascal. The newer
  Delphi has its own `TBinaryWriter` in `Classes`, which hides the one of the program.

### All three studies with Haiku

We decided to add them up after seeing the data, and each used the server of its day. So this is a hint and not a proof.

| | Migrations that work | Programs better / worse | p |
|---|---|---|---|
| Server against none, 46 programs | 123 of 132, against 84 of 132 | 18 / 2 | 0.0002 |
| Server against `build` alone, 36 programs | 65 of 72, against 68 of 72 | 2 / 4 | 0.53 |

`python evals/improvement/compare.py together haiku` with the three `migrations.json` repeats it.

### What to know before you trust this

- **The two builds before the judge were thrown away.** Each time, Delphi skipped 2 of 256 projects without a message, and not the same
  ones. No test had run. `migrate.py` now builds the skipped ones again, in the same way for every arm.
- **After the last code review, three small corrections** went into the frozen server. The same reviewer read them after the runs.
- **The server changed once after this study:** one warning became faster, and is no longer lost when another routine uses the same
  name. The findings of `across_units` on these 46 programs stay the same.
- **The authors.** One saw the title of a commit that sums up the last study. Both used some kinds of problem that programs 01 to 30
  also have, which may favour the new warnings. They did not see each other's programs, and both chose a hotel and a school.
- **One program, 45, can only be judged in Delphi.** One date in program 39 is valid until the end of 2030. No real Delphi 7 was used.
- **Do not compare minutes.** The sessions shared one computer and one Delphi.

`migrations.json` and `warnings.json` hold the data. `count_warnings.py` counts the warnings.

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
