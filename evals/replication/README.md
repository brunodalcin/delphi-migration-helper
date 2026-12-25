# More programs, a second model, and a fairer comparison

The [rules](#why) were committed and pushed before any run. The Git history shows it.

## Results, 25 December 2026

**The main question is not proven, and the server did no better than its tool `build` alone.**

![Migrations that work in Delphi 13](../../docs/charts/replication.svg)

| Work in Delphi 13 | No server | Only `build` | Whole server |
|---|---|---|---|
| Haiku, programs 11 to 20 | 14 of 20 | 20 of 20 | 20 of 20 |
| Haiku, programs 21 to 30, larger | 11 of 20 | 18 of 20 | 14 of 20 |
| Sonnet, programs 11 to 20 | 10 of 10 | 10 of 10 | 10 of 10 |
| Sonnet, programs 21 to 30, larger | 8 of 10 | 10 of 10 | 10 of 10 |
| **All** | **43 of 60** | **58 of 60** | **54 of 60** |

| Question, with the rule fixed before | Programs better / worse / equal | p | Verdict |
|---|---|---|---|
| Whole server against none, Haiku | 6 / 1 / 13 | 0.063 | Not proven: it had to be below 0.025 |
| Whole server against none, Sonnet | 2 / 0 / 18 | 0.50 | Not proven |
| Whole server against only `build`, both | 0 / 3 / 17 | 0.25 | **This study found no value beyond the access to Delphi** |
| Warnings of the new version against `main` | 12 traps gained, 1 lost | 0.003 | **Better**: 58 of 90 traps, before 47. False alarms 5 of 50, before 8 |

What we looked at only after seeing the data, so it is a hint and not a proof:

- **Of the 25 migrations that failed in Delphi, 19 had passed the hidden test in Free Pascal,** in Win32 and Win64.
- **`build` alone against no server:** Haiku does better in 7 programs and worse in none (p = 0.016).
- **The whole server may lead Haiku to Free Pascal.** With all the tools, Haiku called `build` 89 times and `test`, which uses Free Pascal,
  167 times. With only `build`, it called it 221 times. That may be why it lost 6 of 40 and not 2. The next version should be tried with
  Delphi first, on new programs.

### Judges

**All 12 preferred the new version** (rule: at least 10), with 4 or 5 of 5 for how sure they were. They compared `6a3f5b4` with `7d5be15`.
The whole answers are in `judges.json`.

- **What they liked:** the example at the top, the comparison with only `build`, and results that are published although they hurt.
- **What they criticised:** most said that the value of the server beyond `build` is unclear. We agree, and it is the next thing to solve.
- **They found an error of ours.** We had written that all 25 failures had passed in Free Pascal. It is 19 of 25: our count took any answer
  for a pass. We corrected that, and a too strong first sentence in the README, after the judges and did not ask them again.
- **They could guess which version is new,** because this folder is only in one of them.

### What to know before you trust this

- **Two authors, one deviation.** The author of programs 21 to 30 opened one file of the server, `ide.py`, which runs Delphi. It has no
  rules about traps, but our rule forbade it.
- **No Delphi 7.** The old behaviour was checked with Free Pascal in its Delphi mode, and 8 of the 20 programs needed small adaptations
  for that. 5 of the 20 originals are judged only in Delphi.
- **Alike programs.** Some kinds of trap repeat those of programs 01 to 10, and the subjects of 12 and 22 are close. The tests assume
  the code page 1252. No program has a database component.
- **Of the 140 snippets,** 11 could not be proven in the old mode of Free Pascal, and 10 about Delphi's own behaviour rest on what the
  author knows about Delphi 7.
- **Usage limits** stopped some sessions, which were repeated. One session of Sonnet without the server ran out of time, and its
  result works.
- **The first build of the judge was thrown away.** Delphi skipped one of the 360 projects without a message, so the script stopped before
  it ran any test. That project builds alone. Everything was built again in the same way.
- **Do not compare minutes.** The sessions shared one computer and one Delphi.
- No session opened the hidden tests or used the internet, by a search of the logs.

`migrations.json`, `warnings-before.json` and `warnings-new.json` hold the data.

## Why

The [first study](../improvement/README.md) gave 58 of 60 with the server and 33 of 60 without. A reviewer who read it found three
weak points, and they are right:

1. **Only the arms with the server could build in Delphi.** Nobody can tell whether the help comes from the server's analysis or only
   from the access to Delphi.
2. **Ten programs are few, and the 6 runs of one program are not independent.** With the program as the unit, the gain against no
   server holds (p = 0.004), but the one against the version before does not (p = 0.50).
3. **One small model, and small programs.**

## Programs

20 new ones, `11` to `30` in `evals/blind`. Two agents write them. They may not open the server, the tests of the server, or any result.
Programs 21 to 30 are larger: 1,000 to 1,800 lines in 9 to 15 units. Each program is proven in Delphi 13 before it counts: the old
code fails and the solution passes, in Win32 and Win64.

## Arms

| Arm | What Claude has |
|---|---|
| `without` | Its usual tools and Free Pascal |
| `delphi` | The same, and a server that has only the tool `build` |
| `new` | The same, and the whole server |

Claude Haiku 5.5 does 2 rounds, and Claude Sonnet 5.6 does 1: 180 migrations. All other conditions are those of the first study.

## Measure and rules

**A migration works** when the hidden test passes in Delphi 13, in Win32 and Win64, the first time that the judge builds the result.
In the arms with Delphi, Claude has already built its own work before that. **The unit is the program**, not the run. The test is a
sign-flip permutation over the 20 differences, two-sided, `python evals/improvement/compare.py programs`.

- **Main question, for each model:** does the whole server do better than none? Two tests, with the correction of Holm: the smaller p
  below 0.025 and the other below 0.05.
- **Second question:** does the whole server do better than Delphi alone? Both models together, p < 0.05. If not, we say that this
  study found no value beyond the access to Delphi.
- Nothing here compares the server with the version before. That is measured only for the warnings, below.

## Warnings

`evals/stress/blind3.txt`: 140 new snippets, 90 traps and 50 safe ones, by a third agent and proven in Delphi 13. The version in `main`
(`6a3f5b4`) and the new one read them once each. **Better** when the new one finds more traps with p < 0.05 (McNemar, exact, two-sided)
and gives no more false alarms.

## Judges

Before the change goes to `main`, fresh Claude sessions compare the two versions of the whole repository. Each sees them as `A` and
`B`, in random order, with no Git history, and does not learn which one is new. Half of the judges look as a recruiter and half as a senior
engineer. 6 use Claude Sonnet 5.6 and 6 use Claude Opus 5.6.

- **Approved** when at least 10 of 12 prefer the new version (p = 0.04, sign test, two-sided), and a separate review of the code finds
  no defect that blocks the change.
- **What this proves is little.** The judges are models of the same family as the author, and they may like more text. It is a last
  check, and not evidence that the server works.

## For all

1. Each measure runs **once**. If one fails and something is changed, it needs a new test by a new author, and the failure stays here.
2. Runs are repeated only after a usage, network or machine error.
3. A test that is wrong is corrected for every arm, and the correction is listed here.
4. Everything is published, whatever the result.
