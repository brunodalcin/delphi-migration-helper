# delphi-migration-helper

**Legacy Delphi code can compile without a single warning in a modern Delphi and still be broken.**
This project helps Claude Code migrate Delphi 7-2007 code to Delphi 12 or 13, and measures which
modules really work afterwards.

![Abbrevia in Delphi 13](docs/charts/abbrevia.svg)

Abbrevia 3.05 is a real library from the Delphi 7 era. In Delphi 13 it builds for Win32 with nothing but
"deprecated" warnings, and then leaves files out of the zips it writes.

- **An MCP server** with six tools: find risky lines, search the project, propose a diff, apply it
  after approval, test it, and undo it.
- **A module report** for the command line: which modules pass, which fail, and which can only be
  checked in Delphi.
- **An evaluation** with 20 cases, hidden tests, and results checked in Delphi 13.
- **A demo with screens** in [demo](demo/README.md): a small shop system, migrated with the server and
  tested by opening its screens in Delphi 13. The original passes 3 of 24 checks, the migrated one 24.

**Status: early version.** With Opus, Sonnet and Haiku, the scores with and without the server are equal or
nearly so. It has not been shown that Claude migrates better with the server. See [Limits](#limits).

## How it works

```mermaid
flowchart LR
    A[Legacy unit] --> B[analyze<br>risky lines]
    B --> C[search<br>rules in docs and code]
    C --> D[propose<br>diff]
    D --> E{You approve?}
    E -- yes --> F[apply<br>commit on a branch]
    E -- no --> D
    F --> G[test<br>Win32 and Win64]
    G -- fails --> H[undo]
    H --> D
    G -- passes --> I[Module report]
    I -- VCL screens --> J[Check in Delphi]
```

## Module report

```
python -m delphi_migration_helper.report C:/path/to/project
```

![Module report before and after migration](docs/charts/modules.svg)

| State | Meaning |
|---|---|
| passed | It builds, and every test that uses it passes |
| failed | It builds, but a test that uses it fails. The fault may be in a unit it uses |
| compile error | The error is in this module |
| blocked | A module it depends on does not compile |
| untested | It builds, but no test uses it, so nobody knows if it works |
| check in Delphi | Free Pascal cannot decide, for example because it has no VCL screens |

- Tests are `.dpr` programs in a folder named `test`, `tests`, `teste` or `testes`. They exit with 0
  on success. The report runs them on your machine, so use it on code you trust, or add `--no-run`.
- A source that turns Unicode strings off with `{$MODE DELPHI}` never counts as passed. Neither does
  an error known to be a limit of Free Pascal; both become "check in Delphi".
- For screens, it also checks the `.dfm` against the unit: components and event handlers that are
  missing from the code are listed even without Delphi.
- `--json FILE` and `--markdown FILE` save the report. `--baseline FILE` compares it with an older
  JSON report and fails only when a module got worse.
- 400 small generated modules take about 3 seconds. Test programs add to that.

## Tools

| Tool | What it does | Changes files |
|---|---|---|
| `analyze` | Points at lines that Unicode strings, 64-bit pointers or changed list types may break, and shows where each routine is used: code, form events and strings | No |
| `search` | Keyword search in the project's documents and code | No |
| `propose` | Prepares an edit and returns its diff | No |
| `apply` | Asks you to approve the diff, then commits it on the `delphi-migration` branch | Yes |
| `test` | Compiles units and runs test programs for Win32 and Win64 with Free Pascal, and lists only the compiler warnings that are new since the migration began | No |
| `undo` | Reverts one applied change with a new commit | Yes |

- A clean compile without a behaviour test is reported as `review by hand`, never as passed.
- Edits keep the file's encoding and line ends, and stay inside the project folder.
- `test` runs the project's own test programs on your machine. Use it on code you trust.
- `analyze` matches patterns. A unit with no findings is not proven safe.
- Uses are matched by name. A routine with no use found is not proven dead.
- New warnings can only be listed when the old code also builds with Free Pascal. The original Abbrevia
  does not, so there `test` says that it could not compare. No new warnings is not proof either.
- BDE is only reported. Other third-party components are not detected.

## Setup

Needs Python 3.10+, Git, and Free Pascal 3.2.2 for `test`. There are no Python dependencies.
Your Delphi project must be a Git repository with no uncommitted changes.

Clone this repository, then create `.mcp.json` in the folder of your Delphi project:

```json
{
  "mcpServers": {
    "delphi-migration-helper": {
      "command": "python",
      "args": ["-m", "delphi_migration_helper", "."],
      "env": { "PYTHONPATH": "C:/path/to/delphi-migration-helper/src" }
    }
  }
}
```

Open that folder in Claude Code and ask, for example: *Migrate src/MenuAcoes.pas to Delphi 12.*

`apply` asks for approval through MCP elicitation, so the answer comes from you and not from
the model. If your client does not show the question, `apply` refuses to run. That happened in
the Claude desktop app in December 2026. You can then add
`"--approval", "client"` to `args` to rely on the client's own permission prompt. Do not
combine that with a rule that always allows the `apply` tool.

## Results

### Claude alone already solves these cases

| Set | Setup | Solved | Runs per case |
|---|---|---|---|
| `pilot` | Claude Opus 5.6 alone | 10/10 | 1 |
| `hard` | Claude Opus 5.6 alone | 10/10 | 1 |

These were probe runs with subagents, tested with Free Pascal. In the hard set, Claude found the
decisive document in every case, usually by reading all 18. The whole sample system is only about
36 KB, so it fits in context. No tool can show a gain on cases that are already solved.

The server itself completed one migration in a real Claude Code session, on the sample system.

### Smaller models: no clear gain either

| Hard set, 3 rounds of 10 cases | Without the server | With the server |
|---|---|---|
| Claude Haiku 5.5 | 27/30 | 28/30 |
| Claude Sonnet 5.6 | 30/30 | 30/30 |

One case out of 30 is not evidence of a gain. Haiku fails by fixing the unit it was given and leaving another
one that uses the same data, even when the server names it. In Abbrevia both models pass 22 of 22 checks with
Free Pascal in both arms, but all six Haiku runs leave a list type that probably breaks in Delphi 13. The
analyzer knows that trap; Haiku did not run it on that unit. Details: [evals/models](evals/models/README.md).

### The analyzer misses traps it has not seen

![Stress test of the analyzer](docs/charts/stress.svg)

| Set | Traps found, before | Traps found, after | False alarms, before | False alarms, after |
|---|---|---|---|---|
| Used to improve the rules | 10/28 | 28/28 | 6/17 | 3/17 |
| Held out | 3/14 | 10/14 | 4/8 | 3/8 |

Every trap was first proven with Free Pascal: it works in old mode and breaks in Unicode or 64-bit
mode. The first set was committed before the analyzer ran on it, and the held-out set before any
rule changed. The held-out number is the one to trust, with a caveat: the same author wrote the
rules and both sets.

A third set covers list types that became dynamic arrays in Delphi XE2, the trap found in Abbrevia. The
rule finds 6 of 6 traps with 1 false alarm in 5 safe snippets. That is no measure of accuracy, because the
rule was written for this trap. Free Pascal kept the old type, so the proof uses a small unit that
declares both versions.

In a generated system of 300 modules, the module report gave all 300 the expected state in about
20 seconds. The first run got 275: modules with two problems at once were reported as one or the
other depending on the order, which is now fixed.

### Semantic search did not help

![Search comparison](docs/charts/search.svg)

The task is to find one decisive document for each of 20 units. The rule for adopting semantic
search was written before measuring it, and it was not met, so the server uses keyword search with
terms chosen by Claude.

### Delphi 13 agrees with Free Pascal

![Old and migrated cases in Delphi 13](docs/charts/delphi13.svg)

The data is in [delphi/results](delphi/results). On these 20 cases, Free Pascal and
Delphi 13 gave the same pass or fail result in every run. What ran there are the reference
solutions, not the answers Claude gave.

### A real library: a tie

Claude migrated the core of Abbrevia 3.05, a library from the Delphi 7 era, once with the server and
once without it. Both runs passed all 22 hidden checks, which exchange zip, tar and gzip files with
Python, in Free Pascal and in Delphi 13 (chart at the top). The server run left 14 small commits instead of one large one, but did not score
higher. Rules, details and limits: [evals/abbrevia](evals/abbrevia/README.md).

### A library that is already "updated" can still be broken

TurboPack keeps old libraries building in new Delphi versions. We checked three of them in Free Pascal
and in Delphi 13, two against their first versions and LockBox3 against published values. All of them build. Checks passed in Delphi 13, Win32 and Win64 together:

| Library | Current version | With our patch |
|---|---|---|
| SysTools (e-mail attachments, text search, helpers) | 10/44 | 44/44 |
| PowerPDF | 10/28 | 28/28 |
| LockBox3, the control | 40/40 | not needed |

In SysTools, attachments are written in UTF-16 and searching a file finds nothing. In PowerPDF, the euro sign and curly quotes
get the wrong width, so text runs past the margin, and Japanese and Chinese text becomes `?`. The same Claude session
wrote the checks and the patch, and there was no run without the server to compare with.
Details: [evals/turbopack](evals/turbopack/README.md). The method is written down as a skill for Claude Code:
[delphi-migration](.claude/skills/delphi-migration/SKILL.md).

## Limits

- Free Pascal only approximates Delphi. Screens, BDE and third-party components need Delphi itself.
- The Community Edition has no command line compiler, so the Delphi step is done in the IDE.
- The cases are small and synthetic, written by one Claude model and solved by another.
- The analyzer guesses types from one unit at a time and misses traps. No findings does not mean safe.
- Results come from Delphi 13. Delphi 12 was not tested.
- Passing 20 of 20 does not show that migrating a real system this way is safe.

Full write-up of the study, in Portuguese: [docs/relatorio.md](docs/relatorio.md).

## Reproduce

```
python evals/check_all.py
```

This one command proves the cases, tests the server and the report, and stresses the module report. It
needs Python, Git and Free Pascal, and takes about two minutes. GitHub Actions runs
the same command. To look at one result by itself:

```
python evals/validate.py                    # each case worked before, breaks now, can be solved
python evals/stress/stress.py analyze       # what the analyzer misses (--set holdout)
python evals/sample_report.py               # data for the module chart
python evals/charts.py                      # draw the charts from the result files
python evals/retrieval/search.py            # keyword search
```

For semantic search, install `fastembed==0.10.0` and add
`--model sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2` to the last command. To run the
cases in the Delphi IDE, see [docs/validacao-delphi.md](docs/validacao-delphi.md), in Portuguese.

### Evaluation cases

Each case is legacy code that worked in old Delphi, breaks after the upgrade, and has a
known solution. Behaviour is tested, because most of these bugs compile cleanly.

| Set | Cases | What the model sees |
|---|---|---|
| `pilot` | 10 | A few short units and the contract to preserve |
| `hard` | 10 | A 40-unit sample system with 18 documents, and only the name of the unit to migrate |

In the hard set the decisive fact is somewhere in the system: a file layout, a code
convention, or another unit. `case.json` records where, so retrieval can be scored apart
from the final code. The sample system is synthetic and its documents are in Portuguese.

- `evals/cases`, `evals/hard/system`: what the model receives.
- `evals/hidden`, `evals/hard/hidden`: tests, solutions and labels. Never shown to the model.
- `evals/validate.py`: checks that each case worked before, breaks now, and can be solved.
- `evals/run.py`: prepares isolated workspaces and grades them.

```
python evals/validate.py --set hard
python evals/run.py --set hard prepare DIR
python evals/run.py --set hard grade DIR
```

Needs Free Pascal 3.2.2 with the win32 and win64 targets. Free Pascal only approximates
Delphi, but on these 20 cases Delphi 13 gave the same pass or fail result in every run.

## Repository

| Folder | Contents |
|---|---|
| `src/` | The MCP server and the module report |
| `tests/` | Tests of both |
| `evals/` | Cases, hidden tests, the Abbrevia comparison, the TurboPack libraries, the runs with other models, stress tests and chart scripts |
| `.claude/skills/` | The migration method, as a skill for Claude Code |
| `delphi/` | Projects that run the 20 cases in the Delphi IDE, and their results |
| `docs/` | Study report, decisions, charts and Delphi guide, in Portuguese |

## Credits

Comparing with a baseline, refusing binary forms, showing only new warnings and listing uses by kind are
ideas from [claude-delphi](https://github.com/gsut/claude-delphi) (MIT) and its author's
[article](https://medium.com/@gokhan.sut_29411/the-empty-twin-rows-using-claude-code-on-a-legacy-delphi-code-base-9d0f7fbd723a).
No code was copied.

[Abbrevia](https://sourceforge.net/projects/tpabbrevia/) (MPL 1.1) is used in one comparison. Its code is
not in this repository.

[SysTools](https://github.com/TurboPack/SysTools) (MPL 1.1), [PowerPDF](https://github.com/TurboPack/PowerPDF) (LGPL)
and [LockBox3](https://github.com/TurboPack/LockBox3) (MPL 1.1 or LGPL) are kept by TurboPack. Only our patches for
SysTools and PowerPDF are here, each under the licence of its library.

The method used for SysTools is adapted from RepoMod-Bench ([arXiv 2602.22518](https://arxiv.org/abs/2602.22518)).

Independent project, not affiliated with or endorsed by Embarcadero.

## License

[MIT](LICENSE), except `evals/turbopack/powerpdf.patch`, which is under the LGPL,
and `evals/turbopack/systools.patch`, which is under the MPL 1.1.
