# Report: does RAG help Claude migrate Delphi code?

December 2026. Base model: Claude Sonnet 5.6. Compilers: Free Pascal 3.2.2 and Delphi 13 Community Edition.

For the summary of each system, with success and time with and without the MCP, see the
[report by system](report-by-system.md).

## Summary

- **With the current server, 58 of 60 migrations by Claude Haiku work in Delphi 13.** Without a server, 33 of 60, and
  with the version before, 49 of 60. These are 10 small programs with hidden tests, and the rules were written first.
  See the [study](../evals/improvement/README.md).
- **Sonnet migrated all six projects in Delphi 13.** Of the 100 runs, 93 passed everything at the first
  build. Of the other 7, 5 did not compile in Delphi and 2 compiled with wrong results. SysTools only
  passed after Sonnet read Delphi's error.
- **For Sonnet, with and without the server was almost the same:** 47 of 50 with it and 46 of 50 without it.
- **We found no gain from semantic search (RAG with embeddings).** Word search,
  with terms suggested by Claude, was much better. For that reason, semantic search stayed
  out of the tool.
- **Sonnet alone solved the 20 migration cases** that we created, including those that required discovering rules
  hidden in the system's documentation. In one of the two rounds, one case only compiled in Delphi on the second chance.
- **What we built was an MCP server** that organises the migration: it points out risks, looks up rules
  in the project, asks for approval, tests and undoes. It has already completed a migration in a real session.
- **The 20 reference solutions pass in Delphi 13,** in 32 and 64 bits.
- **In Abbrevia, a real library,** 2 of 2 runs with the server passed everything in Delphi 13, and 1 of 2 without it.
- **Haiku improved on one trap with the new warning from `test`:** from 10 in 20 to 20 in 20 in the menu case.
  In the set of 10 cases it is still a tie, 29 of 30 with the server and 28 of 30 without it.
- **A small system with screens was migrated with the server** and passed 24 of 24 tests in Delphi 13.
  The original, which also compiles, passes 3. The details are in [demo](../demo/README.md).
- **We have not proved** a gain for Sonnet, for large systems with many screens and a database, or in time.

## What is being built

`delphi-migration-helper` helps Claude Code take code from Delphi 7 to 2007 to Delphi 12.
MCP is the protocol that lets Claude use external tools. The server offers seven:

| Tool | Function |
|---|---|
| `analyze` | Points out lines that may break and how to fix them, related units and where each routine is used. Without a unit, it says where to start |
| `search` | Looks for rules in the project's documents and code |
| `propose` | Prepares the change and shows the diff, without altering anything |
| `apply` | Applies the approved change on a separate branch |
| `test` | Compiles and tests in Free Pascal in 32 and 64 bits, and shows only the new warnings |
| `build` | Builds in Delphi for Win32 and Win64, returns its messages and, if asked, runs the program |
| `undo` | Undoes a specific change |

Claude understands the code and writes the fix. The server provides information and control.

## Why this problem

Many old Delphi systems are still in use. Two changes in the language make the
upgrade risky:

- **Unicode, in Delphi 2009:** each character of a `string` went from 1 to 2 bytes.
- **64-bit, in Delphi XE2:** a memory address no longer fits in an `Integer`.

The danger is that old code often **compiles without errors and fails later**. In the 10 simple
cases of this study, all compile in the new mode and all give wrong results in 64 bits: files with
wrong bytes, overwritten memory or truncated addresses. So here "correct" means
compiling and passing a behaviour test.

## The question about RAG

RAG means finding relevant information and giving it to the model before it answers. The initial idea
was to index Delphi migration rules and measure whether Claude would get more right with them.

We advanced in three steps.

### 1. Does Claude already know how to migrate?

We created 10 short cases, with the format to preserve described in the task. **In Free Pascal,
Sonnet got 10 of 10 right in both rounds**, without help. General Delphi rules would add nothing in these cases.

### 2. And when the rule is hidden in the system?

We built a fictional shop system, with 40 units and 18 documents, some of them out of date.
Claude received only the name of the unit. It had to discover, for example, that the scale only reads
Windows-1252, or that another program still in Delphi 7 reads the same file.

**In Free Pascal, Sonnet got 10 of 10 right again**, in both rounds without the server. The whole system is about
36 KB, so the model can read all of it. The set tests the discovery of rules, not scale.

### 3. And in a base too large to read whole?

We measured only the search, without Claude migrating anything. For each of 20 units, there was one decisive
document among 3,000 others. The table shows how many times it was among the first 10:

| Search | Document uses the words of the code | Document uses other words |
|---|---|---|
| By words | 20/20 | 0/20 |
| Semantic | 8/20 | 1/20 |
| Both combined | 14/20 | 1/20 |
| **By words, with Claude's synonyms** | **20/20** | **11/20** |

![Search in 3,000 documents](charts/search.svg)

The criterion was written before the measurement: semantic search would only go in if it found at least 4
more documents in the second column, without losing more than 1 in the first. **It met neither
of the two conditions.**

The zero in the first row is not a finding: those texts were written on purpose without the
words of the code. That is why we added the last row before measuring semantic search. The
synonyms came from a Claude that saw only the code, never the documents.

## Validation in Delphi 13

We ran the 20 cases in Delphi 13 Community Edition (compiler 37.0), on 23 December 2026:

| Code | Win32 | Win64 |
|---|---|---|
| Migrated (reference solutions) | 20 of 20 | 20 of 20 |
| Old, unchanged | 5 of 20 | 0 of 20, with 1 that does not compile |

- **Free Pascal was a good substitute in these cases:** the same cases passed and failed in both
  compilers.
- **Delphi did not warn of the danger.** The old code compiled in 64 bits with 0 errors and 0 warnings, with
  the options of this project, and no case worked. Compiling is not enough as proof.

What ran here were the reference solutions. The results are in [delphi/results](../delphi/results).

## Stress test of the analysis

We wrote 45 new snippets: 28 with a trap and 17 safe, but similar. Free Pascal proved each
one. They were frozen in a commit before the analysis ran on them. Later, a second set,
with 14 traps and 8 safe snippets, was frozen before we changed any rule.

![Stress test](charts/stress.svg)

| Set | Traps found before | After | False alarms before | After |
|---|---|---|---|---|
| Used to improve the rules | 10 of 28 | 28 of 28 | 6 of 17 | 3 of 17 |
| Held out, measured once | 3 of 14 | 10 of 14 | 4 of 8 | 3 of 8 |

- **The number to trust is that of the held-out set.** Even that one is optimistic, because the same author
  wrote the rules and both sets.
- **The improvement came from looking at the declared type of the variables**, and not only at the text of the line.
- **The 4 misses were left unfixed at first,** to keep the measure honest. That set is now open, and the current rules find
  all 14.
- **The current measure uses traps by other authors,** who did not see the rules, each proven in Delphi 13. `analyze` finds 49 of
  80, against 36 before, with 9 false alarms in 40 safe snippets, against 14. It gained nothing for 64 bits.
  See the [study](../evals/improvement/README.md).
- **The report by module got 300 of 300 right** on a generated system. The first time it was 275: a
  module with two problems at once could receive one status or the other, depending on the order.

## A real library: Abbrevia 3.05

It is the core of a zip library from the Delphi 7 era. The rules and the hidden test were committed before the first
run.

- **Not migrated, Abbrevia is misleading:** in Delphi 13 it compiles in Win32, with only deprecated-function
  warnings, and writes zips with 2 of the 5 files. In Win64 it does not compile.
- **The probable cause is `PPointerList`,** which became a dynamic array.

The Sonnet runs are in the next section. Details in [evals/abbrevia](../evals/abbrevia/README.md).

## All the migrations with Sonnet 5.6

Sonnet migrated every project in two rounds with the server and two without. The same program
(`evals/harness.py`) prepares, runs and grades everything. The rules were committed before the first
run. The grading was done in Delphi 13, in Win32 and Win64.

![Each Sonnet run in Delphi 13](charts/sonnet.svg)

- **In SysTools, none of the 4 runs compiled at first.** Sonnet brought back two `Upcase` routines
  from the old version, and Delphi 13 cannot choose between them and its own.
- **We gave a second chance,** with Delphi's error message and nothing else. The rule was written after the
  failure and before the new attempt. The 5 runs that did not compile passed everything.
- **One Abbrevia run without the server crashes in Delphi,** with an access violation. It kept
  `PPointerList`, the trap that the server points out. Both runs with the server replaced the type.
- **One PowerPDF run with the server** only writes Japanese correctly on a Japanese Windows.
- **Free Pascal is not enough.** Of the 7 runs that failed in Delphi, 6 had passed everything there.
- **We proved the cause:** with only that type replaced, the same copy passes 22 of 22.
- **On the screens, 24 of 24 scenarios** in all four runs. The original passes 3.

Details in [evals/results](../evals/results/README.md).

## Sonnet 5.6 and Haiku 5.5 on the hard cases

We ran the 10 hard cases with both models, 3 times on each side, and graded them in Free Pascal.

| Cases solved | Without the MCP | With the MCP |
|---|---|---|
| Haiku 5.5 | 27 of 30 | 28 of 30 |
| Sonnet 5.6 | 30 of 30 | 30 of 30 |

- **One more case in 30 does not prove an advantage.** Haiku does meet the criterion written beforehand, but the
  criterion was loose: a difference like that easily appears by chance.
- **Haiku always fails in the same way:** it fixes the unit it was asked to and leaves another that uses the same data.
- **The warning was not enough.** In the menu case, `analyze` pointed out the two related units in all 3 rounds, and in
  2 of them Haiku left at least one unfixed.
- **`apply` was hardly used,** in 11 of 60 runs. In the others, the model edited the files directly and
  the server's trail of commits was not left.

In Abbrevia, in Free Pascal, all passed 22 of 22: Haiku in 3 runs on each side and Sonnet in 1.

- **Haiku's result is probably optimistic.** In all 6 runs it kept `PPointerList`, the probable cause
  of the original Abbrevia failing in Delphi 13. Free Pascal does not show this problem. Sonnet
  replaced the type. Later we compiled Haiku's 9 versions in Delphi 13, and **none
  passed**: 8 do not compile in at least one of the targets, and the other passes 12 of 22.
- **`analyze` points out this trap,** but Haiku did not run it on that unit.

A first round of 40 runs was discarded: the permissions blocked the compiler, more on the side without the
MCP. Details in [evals/models](../evals/models/README.md).

### The warning about remaining risks

Haiku skipped units that `analyze` had already pointed out. So `test` now returns `risks_left`, the
list of places that still have a known trap, including in related units.

![Haiku in the menu case](charts/risks.svg)

- **In the menu case, the rule written beforehand was met:** 20 of 20, against 14 of 20 without the server and 10 of 20
  with the old server.
- **In Abbrevia, the rule was not met.** `PPointerList` was removed in 2 of 3 runs, and we required 3 of 3.
  Before it was 0 of 6.
- **In the 10 cases, a tie:** 29 of 30 with the new server and 28 of 30 without it.
- **It is not a held-out test.** The warning was created after we saw these errors.

## Libraries that had already been "updated": SysTools, PowerPDF and LockBox3

TurboPack keeps all three compiling in the new versions of Delphi. The question was whether they still do what
they did in Delphi 7. The current and the fixed versions ran in Delphi 13; the originals, in Free Pascal.

| Version | Win32 | Win64 |
|---|---|---|
| Original SysTools, compiled as in Delphi 7 | 22/22 | not applicable |
| Current SysTools | 6/22 | 4/22 |
| SysTools with our patch | 22/22 | 22/22 |
| Original PowerPDF, compiled as in Delphi 7 | 14/14 | not applicable |
| Current PowerPDF | 5/14 | 5/14 |
| PowerPDF with our patch | 14/14 | 14/14 |
| Current LockBox3, unchanged | 20/20 | 20/20 |

- **In the current SysTools, e-mail attachments and file search do not work.** Attachments come out in UTF-16, and the
  search finds nothing. The library compiles without errors.
- **The current PowerPDF gets it wrong without warning.** `€`, curly quotes and dashes get the wrong width, and a
  right-aligned text goes 56 points past the margin. Japanese and Chinese text becomes `?`.
- **The defect had already been noticed and half fixed.** In 2016 the array of widths became a
  dictionary, because it "was too small". The read outside the array ended, and the width remained wrong.
- **The method came from RepoMod-Bench** ([arXiv 2602.22518](https://arxiv.org/abs/2602.22518)): the original program
  is the judge, the same tests run on all versions, and compiling is measured separately from working. It became a
  skill in `.claude/skills/delphi-migration`.
- **Delphi 13 found an error in our test program,** which Free Pascal did not show. We fixed it and
  ran everything again.
- **LockBox3 is the control:** in the parts tested, there was nothing to migrate.
- **It is not a comparison with and without the MCP.** The same Claude session chose the tests and wrote the patch.

Details in [evals/turbopack](../evals/turbopack/README.md).

## Where RAG stands today

- **Embeddings:** out of the tool. The code of the comparison remains in `evals/retrieval`.
- **Information retrieval:** remains. Claude chooses the terms, `search` returns passages of the
  project, and Claude uses them in the migration. It is a word search driven by the model.
- **Training a search model:** was not done. The criterion for continuing was not met.

The conclusion holds for this test: a small model, untrained, queried with names from the code.
A larger or trained model may do better.

## What else we found

- **Looking beyond the unit is essential.** In the menu case, fixing only the unit requested does not solve it:
  two others also truncate the address stored in `Tag`.
- **Preserving the old format is not always right.** In one case, the documentation requires the
  migrated program to start using the new protocol.
- **Claude found defects in our material,** including an error that was also in a
  reference solution. It was fixed.
- **Approval was the weak point in real use.** The app did not display the question asked by the server, and
  nothing was changed. On the second attempt, approval was left to the app, and the migration was completed.
  In that mode, an "always allow" rule removes the confirmation.

## Limits

- **Only Delphi 13 was used;** version 12 was not tested. Haiku's answers in the
  small cases were checked only in Free Pascal.
- **The cases are synthetic and small,** created by one Claude model and solved by another. That
  may favour Claude.
- **There are few runs:** four per project with Sonnet. They show that it can be done,
  and not how often it works.
- **Isolation depended on instructions.** We checked the logs and found no access to the tests.
- **The 24 of 24 traps pointed out by `analyze` do not measure precision.** The rules were written
  by someone who knew the cases, and adjusted after two misses.
- **Screens** were only evaluated in one small system, which we wrote ourselves.
- **BDE, FireDAC and third-party components** were not evaluated.

Getting 20 of 20 right does not mean that migrating a real system this way is safe.

## Next steps

1. **Migrate a project with screens** that we did not write and test it in Delphi 13.
2. **Measure the current server on large projects and with Sonnet,** with at least 3 runs on each side. The new study has
   only small programs and Haiku.
3. **Measure whether the list of uses and the new warnings help** in a migration. In the tests with
   Sonnet and Haiku they already existed, but their effect was not measured separately.
4. **Repeat SysTools with the new warnings from `test`,** which point out errors that only Delphi reports, such as
   ambiguous calls to `UpCase`. They catch the 7 failures already seen, but it remains to be measured whether Sonnet passes
   at the first attempt with them.

## How to reproduce

```
python evals/check_all.py
```

It runs all the checks and needs Python, Git and Free Pascal. The instructions for semantic search are in the
[README](../README.md). The decisions and criteria, in the
order in which they were made, are in the [specification](specification.md).
