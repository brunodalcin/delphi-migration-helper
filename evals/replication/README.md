# More programs, a second model, and a fairer comparison

**No results yet.** These rules were committed and pushed before any run. The Git history shows it.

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
