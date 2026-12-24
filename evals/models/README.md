# Other models, with and without the server

The first runs used Claude Opus 5.6 only, and it solved everything. A smaller model leaves more room
for the server to help. The rules below were written before the first run that counts.

**Result: no clear gain from the server.** Sonnet solved everything with and without it. Haiku failed a few
cases in both arms. In Abbrevia, Haiku left a trap in the code that Free Pascal cannot show.

## Results, 23 December 2026

| Hard set, 3 rounds of 10 cases | Without the server | With the server |
|---|---|---|
| Haiku 5.5, solved | 27/30 (9, 9, 9) | 28/30 (10, 9, 9) |
| Sonnet 5.6, solved | 30/30 | 30/30 |
| Haiku, mean time and list price | 82 s, $0.012 | 76 s, $0.013 |
| Sonnet, mean time and list price | 70 s, $0.114 | 64 s, $0.145 |

- **One case out of 30 is not evidence.** For Haiku the rule below is met to the letter, because the server
  arm has one more case and is never behind. The rule was too weak: chance alone gives such a difference
  easily. We do not claim a gain.
- **Haiku fails in one way:** it fixes the unit it was given and leaves another unit that uses the same data.
  This is h04 (once without the server, twice with it) and h10 (twice without it).
- **The server warned, and Haiku did not act.** In all three h04 runs `analyze` named both related units. In
  two of them Haiku left at least one unfixed, and said so in its report.
- **`apply` was rarely used:** 6 of 30 runs with Haiku and 5 of 30 with Sonnet. The rest edited the files
  directly, so the server left no trail of commits for them. In at least one run Haiku said it avoided `apply`
  because nobody could approve it.

| Abbrevia, Free Pascal | Without the server | With the server |
|---|---|---|
| Haiku, 3 runs, hidden checks | 22, 22, 22 of 22 | 22, 22, 22 of 22 |
| Sonnet, 1 run, hidden checks | 22 of 22 | 22 of 22 |
| Haiku, minutes | 14, 19, 16 | 9, 14, 15 |
| Sonnet, minutes | 21 | 12 |
| Haiku, runs that left `PPointerList` in the deflate code | 3 of 3 | 3 of 3 |
| Sonnet, the same | 0 of 1 | 0 of 1 |

- **Haiku's 22 of 22 is probably too good.** `PPointerList` is the likely reason why the original Abbrevia
  breaks in Delphi 13. Free Pascal kept the old type, so the checks cannot see it. Opus and Sonnet replaced
  it. The Haiku copies were not run in Delphi, so this is a prediction. The question was asked after seeing
  the scores and is not part of them.
- **`analyze` does flag it,** on 4 lines of `AbDfInW.pas`. Haiku ran `analyze` only on `AbUtils.pas`, or not
  at all, and `test` said nothing about it.

The data is in `results.json` and `abbrevia.json`. All transcripts were searched: no run used the internet, this
repository or another run's folder. The migrated sources are not published.

## What is compared

- **Models:** Claude Haiku 5.5 and Claude Sonnet 5.6, both at medium effort.
- **Arms:** `without`, with the usual tools of Claude Code, and `with`, with the same tools plus the MCP
  server. Same prompt and task text; the prompt does not mention the server.
- **Cases:** the 10 cases of the `hard` set, each in its own folder and Git repository.
- **Both arms** have Free Pascal and are told where it is. Neither has the internet or subagents.
- `apply` runs without a question, because nobody is there to answer.

## How it is judged

1. **Main measure:** cases solved. The hidden test must pass for Win32 and Win64 with Free Pascal.
   A run that turns Unicode strings off does not count.
2. **Also recorded:** time, turns, tokens, list price, calls to the server and refused commands.
3. **Goal: 3 runs per case, model and arm.** Runs may stop early because of the plan's usage limit,
   never because of the results. A run that ends on a usage or network error is repeated.
4. **The server counts as helpful** for a model only if it solves more cases in total and is not behind in
   any single round. A tie or a loss is published like any other result.
5. If both arms solve everything for a model, this set cannot tell them apart for that model.

## Abbrevia, a harder task

Written after the thrown-away round, which suggested that the `hard` set may be too easy for these models too,
and before any Abbrevia run with them.

- Same start, task text and 22 hidden checks as in [the pilot with Opus](../abbrevia/README.md), and the same
  two arms, prompt, effort and permissions as above. A run stops after 60 minutes and is graded as it is.
- **Main measure:** checks passed, out of 22. Goal: 3 runs per arm with Haiku and, because it costs much
  more of the plan's limit, at least 1 per arm with Sonnet.
- **The server counts as helpful** only with at least 3 runs per arm, a higher mean, and its worst run at
  least as good as the best run without it. One run per arm only shows whether the task is feasible.

## Second measurement: `test` now lists the risks that remain

The first measurement showed that Haiku skips units that `analyze` names, or never runs `analyze` on the unit
with the trap. So `test` now returns `risks_left`: places that still match a known trap, in the tested units
and in related ones. It never says passed while a changed library type remains, which Free Pascal cannot show.

These rules were written after the change and before any run with it. Haiku only, same setup as above.

1. **h04, 20 runs in each of 3 arms:** without the server, with the old server, with the new one. The new
   server helps here only if it solves more than both others with p < 0.05 (Fisher's exact test, one-sided).
2. **Abbrevia, 3 runs with the new server,** compared with the 6 earlier Haiku runs, which all left
   `PPointerList`. It helps only if all 3 remove it and still pass 22 of 22.
3. **All 10 cases, 3 rounds, without and with the new server,** to see whether anything got worse. A difference
   of a few cases here is not evidence, as said above.
4. **This is not a held-out test.** The change was designed after looking at h04 and Abbrevia. A gain shows that
   the warning works for these traps, not that Haiku migrates better in general.

### Result, 24 December 2026

| Haiku on h04, 20 runs per arm | Solved |
|---|---|
| Without the server | 14/20 |
| Old server | 10/20 |
| **New server, with `risks_left`** | **20/20** |

1. **h04: the rule is met.** p = 0.010 against no server and p = 0.0002 against the old server.
2. **Abbrevia: the rule is not met.** All 3 runs pass 22 of 22, and 2 of 3 removed `PPointerList`. It was 0 of 6
   before, but the rule asked for 3 of 3.
3. **All 10 cases: a tie.** 29/30 with the new server and 28/30 without. Nothing got worse.

Data: `h04-old-server.json`, `h04-new-server.json` (which also holds the arm without the server),
`results-new-server.json` and `abbrevia-new-server.json`.

## Known limits

- Free Pascal only. The Haiku versions of Abbrevia were built in Delphi 13 later, and **none of the nine passed**:
  see [the results](../results/README.md). Read the Abbrevia scores on this page with that in mind.
- The hard set has only 10 cases, and Sonnet solves all of them, so it cannot show a gain for Sonnet.
- Opus was not run again under these conditions, so its earlier scores are not directly comparable: it was not
  told about Free Pascal in the task text of the hard set.
- 4 of 120 runs had one command refused each, mostly deletions of build files. All 4 solved their case.

## Reproduce

```
python evals/models/cases.py run DIR --round 1
python evals/models/cases.py grade DIR --json evals/models/results.json
python evals/models/abbrevia.py run START OTHER_DIR --models haiku --rounds 1 2 3
python evals/models/abbrevia.py grade OTHER_DIR --json evals/models/abbrevia.json
```

This uses your Claude plan. The 120 runs of the hard set took about a quarter of the 5-hour limit of a Pro plan.

## Runs that were thrown away

- **Trials** used to check the setup: 2 runs, and later 16 after the change below.
- **A first full round, 40 runs.** Commands were allowed from a fixed list, and it often refused Free Pascal
  itself, mostly in the arm without the server, which depends more on the shell. The score was 39 of 40:
  Haiku without the server failed h04, in a run where every compilation had been refused. That is a fault
  of the setup and not of the model. Two more rounds had started and were stopped before being graded.

Since then both arms use the automatic permission mode of Claude Code. The rules above did not change, and
all rounds were started again in a new folder.
