# Is this version better than the one before?

**Yes for the warnings and the README. For migrations, yes against no server, and not proven against the version before.**

- **Migrations by Claude Haiku that work in Delphi 13:** 58 of 60 with this version, 49 of 60 with the one before, 33 of 60 without
  a server.
- **Warnings:** 49 of 80 traps found, against 36. **README:** as many right answers as before, with 23% fewer words. Both passed only at
  the second attempt.

**Corrected after publication.** Independent reviewers read this page and found three faults in what we had said:

1. **Only the arms with the server could build in Delphi.** The arm without it was told "There is no Delphi here". So 33 against 58
   measures the server *and* the access to Delphi. The [next study](../replication/README.md) separates them.
2. **The gain over the version before is not proven for other programs.** The p = 0.002 below mixes the 6 runs of one program as if they
   were independent. With the program as the unit, p = 0.50: two programs are better, one is worse, and seven are equal. Against no server
   the same test gives p = 0.004.
3. **"At the first build" was unclear.** It is the first time that the judge builds the result. Before that, Claude had already
   built its own work 2.5 times on average with the new server, and 4.3 with the old one.

Also, the rules, tests and results came in one commit, so the only proof of their order is our own `frozen.json`. The next study
pushes its rules first.

![Migrations that work in Delphi 13](../../docs/charts/improvement.svg)

The results come after the rules, further down.

Three measures compare the new version with commit `93f4b3c`, "the old version". These rules were written before
the new code existed and before any of the new tests ran. `python evals/improvement/freeze.py` keeps their checksums.

## Why new tests were needed

The earlier study gave 174 minutes with the server and 224 without it. **That is not evidence of a gain.** When the
25 tasks are compared one by one, a difference that large appears by chance about 1 time in 3 (p = 0.32, sign-flip
permutation test over tasks). Two tasks, Abbrevia and LockBox3, make up almost all of it, and the price was the same.
Claude Sonnet also passes 93 of 100 of those runs, which leaves almost no room to see an improvement.

## Rules

**Who writes the tests.** Agents that were not allowed to open the server, the earlier test sets or the research wrote
all three tests. The author of the new version does not read them before measuring it, except to correct a test that is
broken. Such corrections are listed here and apply to every version.

- **One leak, found before anything was measured.** The author of the quiz sent its questions and answers to the session
  that changes the server. So that session does not rewrite the README: a separate agent does, which has not seen the
  quiz and is not told what it asks.

### A. Warnings: `evals/stress/blind.txt`

60 snippets, 36 with a trap and 24 safe ones that look alike, each proven with Free Pascal.

- **Measure:** traps found with the right kind, and false alarms.
- **Better** when it finds more traps with p < 0.05 (McNemar, exact, two-sided) and gives no more false alarms than before.

### B. Migrations: `evals/blind`

10 small programs, with problems in at least two units. In most, at least one problem does not show in Free Pascal.
Claude Haiku 5.5 at medium effort migrates each one, 6 times per arm, 180 runs in all:

| Arm | What Claude has |
|---|---|
| `without` | Its usual tools and Free Pascal |
| `old` | The same, and the old server with `build` |
| `new` | The same, and the new server with `build` |

- **Measure:** the hidden test passes in Delphi 13 for Win32 and Win64 at our first build.
- **Compared:** `new` with `without`, and `new` with `old`. The test is a permutation of the arms inside each program,
  two-sided. With two comparisons, the smaller p must be below 0.025 and the other below 0.05 (Holm).
- **Also shown:** price, output tokens, turns, minutes and failed tool calls. None of them decides.
- 60 runs per arm can show a large difference, such as 50% against 80%. A small one would not show, so "no evidence" does
  not mean "equal".
- Price and tokens say more than minutes, because sessions share the machine and wait for each other's Delphi.

### C. README: `evals/docs/quiz.json`

24 questions of a first-time visitor. Fresh Claude Haiku readers get only one version of the README, 5 readers per version.

- **Measure:** right answers. The test is a sign-flip permutation over the questions, two-sided.
- **Better** when more answers are right with p < 0.05, or when no fewer are right and the text is at least 20% shorter.

### For all three

1. The new version is measured **once** on each test. If it fails and is changed again, it needs a new test by a new
   author, and the failed attempt stays on this page.
2. Runs are repeated only after a usage, network or machine error.
3. Everything is published, whatever the result.

## A, first attempt: not better

| Blind set, 60 snippets | Old | First new version |
|---|---|---|
| Traps found | 24 of 36 | 27 of 36 (3 gained, 0 lost, p = 0.25) |
| False alarms | 9 of 24 | 10 of 24 |

The rule was not met. This set was then opened, to learn from it. Half of the false alarms came from one rule, which warned
at every `AnsiString`. The missed traps were mostly sizes written as a number and text given to routines of a DLL.

### A, second attempt: rules written before the measurement

A new agent, with the same prohibitions, wrote `evals/stress/blind2.txt`: 120 snippets, 80 traps and 40 safe ones, each proven
in **Delphi 13** and not only in Free Pascal. It chose the traps by how common it thinks they are in real code. There is a third
kind, `delphi`: changes of the compiler or the library that are neither about text nor about 64 bits.

The rule is the same: more traps with p < 0.05, and no more false alarms. The result by kind is also shown.

### A, second attempt: better

| Second blind set, 120 snippets | Old | New |
|---|---|---|
| Traps found | 36 of 80 (45%) | **49 of 80 (61%)**: 15 gained, 2 lost, p = 0.002 |
| of text (`unicode`) | 24 of 40 | 32 of 40 |
| of 64 bits (`win64`) | 11 of 22 | 10 of 22 |
| other changes (`delphi`) | 1 of 18 | 7 of 18 |
| False alarms | 14 of 40 | **9 of 40** |

- **The rule is met.** The new version finds more and warns less in code that is fine.
- **Nothing was gained for 64 bits,** and 31 of the 80 traps still give no warning of the right kind. An empty answer does not
  mean that a unit is safe.
- The server did not change after this measurement. The version in `frozen.json` is the one that made the migrations below.

## B: better by our rule

| 60 migrations per row, Claude Haiku 5.5 | Work in Delphi 13 | 95% interval | Mean and median price | Mean minutes |
|---|---|---|---|---|
| Without a server | 33 (55%) | 42% to 67% | $0.059, $0.029 | 3.3 |
| Old server | 49 (82%) | 70% to 89% | $0.038, $0.034 | 4.4 |
| **New server** | **58 (97%)** | 89% to 99% | $0.084, $0.037 | 4.6 |

New against no server: p = 0.00001. New against old: p = 0.002. Both parts of the rule are met, but the rule was too weak:
see the correction at the top.

| Program | 01 | 02 | 03 | 04 | 05 | 06 | 07 | 08 | 09 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Without | 3 | 5 | 6 | 2 | 1 | 5 | 5 | 2 | 3 | 1 |
| Old | 6 | 6 | 6 | 6 | 6 | 6 | 6 | **1** | 6 | **0** |
| New | 6 | 6 | 6 | 5 | 6 | 6 | 6 | **6** | 6 | **5** |

**What made the difference**

- **Without a server, 15 of the 27 failures did not build in Delphi** and 12 built with wrong results. 52 of the 60 runs passed
  everything in Free Pascal.
- **The old server already removed every refusal,** because Claude could build in Delphi. All its 11 failures built and gave wrong
  results on Win64, in two programs.
- **In those two, the new server let Claude run its own test in Delphi.** `analyze` gave no warning for the problem in either:
  a list count that arrives as a 64-bit number, and `Power`, which loses precision on Win64. Claude saw the test fail, or
  compared both targets, and corrected it.

**What it does not show**

- **The gain over the old server rests on 2 programs of 10.** In the other 8 it had nothing left to gain. The p value is about these
  10 programs, and not about how often such problems occur in yours.
- **The new server is slower than no server,** by about a minute per program, and its mean price is higher. A few long sessions
  raise the mean, up to $0.81; the median is close to the old one.
- The programs have 250 to 600 lines and were written by an agent. Claude Sonnet and large systems were not measured with this
  version.
- Nobody used `apply` with the new server, so these runs say nothing about approval and undo.
- 9 sessions met the usage limit of the plan and were repeated. No session looked outside its folder, used the internet or
  turned Unicode strings off.

Every run is in `migrations.json`.

## C, first attempt: not better

| 24 questions, 5 readers per version | Old README | First new one |
|---|---|---|
| Right answers | 93.3% | 94.2% (p = 1) |
| Words | 1,319 | 1,485 |

The rule was not met: the answers are as good as before, and the text is 13% longer. The old README already left little room for more
right answers.

### C, second attempt: rules written before the measurement

- **Text:** a new agent, which sees no quiz, shortens the README without losing facts.
- **Quiz:** another agent, which sees no README, writes 40 harder questions in `evals/docs/quiz2.json`. Each answer must be true for
  the old and the new version, so the new text wins nothing by describing new features.
- **Readers:** 10 per version. The rule is the same: more right with p < 0.05, or no fewer right and at least 20% shorter.

### C, second attempt: better, because it is shorter

| 40 questions, 10 readers per version | Old README | New README |
|---|---|---|
| Right answers | 80.0% | 80.5% (p = 0.90) |
| Words | 1,319 | **1,019 (23% fewer)** |

- **The rule is met by its second part.** Nobody understands more than before; the same is said in less text.
- **One fact became harder to find:** that none of Haiku's 9 Abbrevia migrations worked in Delphi 13 (10 readers before, 5 now).
- Some answers are missing or hard to find in both versions, such as that the small test cases were written by a Claude model.

## Repeat

```
python evals/stress/stress.py analyze --set blind2
python evals/improvement/migrate.py run C:/some/folder --old C:/old/version/src --rounds 1 2 3 4 5 6
python evals/improvement/migrate.py build C:/some/folder
python evals/improvement/migrate.py judge C:/some/folder --json evals/improvement/migrations.json
python evals/improvement/compare.py migrations evals/improvement/migrations.json
python evals/improvement/compare.py programs evals/improvement/migrations.json
python evals/improvement/readers.py C:/old/version/README.md README.md --quiz evals/docs/quiz2.json --readers 10 --json quiz.json
python evals/improvement/compare.py quiz quiz.json
```

The migrations use your Claude plan and open Delphi.
