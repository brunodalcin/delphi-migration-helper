# The evidence, and where it is

Every number in this repository comes from a script and a result file in one of these folders. The compiler and a hidden test decide,
and no person or model gives points. `python evals/check_all.py` checks all that needs only Python, Git and Free Pascal.

## The model we measure with

**Claude Haiku 5.5.** We chose it on 25 December 2026, after comparing both models in all studies:

| Migrations that work | Haiku, no server | Haiku, server | Sonnet, no server | Sonnet, server |
|---|---|---|---|---|
| [improvement](improvement/README.md), Delphi 13 | 33 of 60 | 58 of 60 | | |
| [replication](replication/README.md), Delphi 13 | 25 of 40 | 34 of 40 | 18 of 20 | 20 of 20 |
| [delphi-first](delphi-first/README.md), Delphi 13 | 26 of 32 | 31 of 32 | | |
| [models](models/README.md), 10 cases, Free Pascal | 27 of 30 | 28 of 30 | 30 of 30 | 30 of 30 |

- **Sonnet 5.6 solves nearly all of these programs alone,** so they cannot show whether the server helps it. Haiku leaves room to measure.
- **So our conclusions are about Haiku.** We do not claim that the server helps a stronger model. The Sonnet data stays here, as a record.
- **Haiku has a limit too:** none of its 9 migrations of a real library, Abbrevia, works in Delphi 13. Only Sonnet did that.

## Read these first

| Folder | Question |
|---|---|
| [delphi-first](delphi-first/README.md) | The newest: 16 larger programs. Is the server better when it uses Delphi and not Free Pascal? |
| [replication](replication/README.md) | 20 programs. How much of the help is only the access to Delphi? |
| [improvement](improvement/README.md) | The first: 10 small programs, against no server and against the version before |

`blind/` holds the 46 programs of these three studies, and `stress/` the short snippets that measure the warnings of `analyze`.

## Earlier studies, most with Sonnet

| Folder | Question |
|---|---|
| [registration](registration/README.md) | Does it work on a program with screens and a database that somebody else wrote? |
| [results](results/README.md) | How often does Claude Sonnet 5.6 succeed, in 100 migrations? |
| [models](models/README.md) | And smaller models? |
| [abbrevia](abbrevia/README.md), [turbopack](turbopack/README.md) | What is broken in four real libraries, and does a patch correct it? |
| `cases/`, `hard/`, `hidden/` | The first 20 cases and their hidden tests |
| [retrieval](retrieval/README.md) | Is semantic search better than words? No |

## Tools

- `delphi_build.py` builds a folder of projects in Delphi with nobody at the keyboard, also in the Community Edition.
- `harness.py`, `run.py` and `models/cases.py` prepare, run and grade the older studies. `improvement/migrate.py` does it for the newer.
- `charts.py` draws every chart from the result files, so that they cannot disagree with the data.
