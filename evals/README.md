# The evidence, and where it is

Every number in this repository comes from a script and a result file in one of these folders. The compiler and a hidden test decide,
and no person or model gives points. `python evals/check_all.py` checks all that needs only Python, Git and Free Pascal.

## The model we measure with

**Claude Haiku 5.5.** Our conclusions are about it, and we do not claim the same gain for other models.

| Migrations that work | No server | Server |
|---|---|---|
| [improvement](improvement/README.md), Delphi 13 | 33 of 60 | 58 of 60 |
| [replication](replication/README.md), Delphi 13 | 25 of 40 | 34 of 40 |
| [delphi-first](delphi-first/README.md), Delphi 13 | 26 of 32 | 31 of 32 |
| [models](models/README.md), 10 cases, Free Pascal | 27 of 30 | 28 of 30 |

**Its limit:** none of its 9 migrations of a real library, Abbrevia, works in Delphi 13.

## Read these first

| Folder | Question |
|---|---|
| [delphi-first](delphi-first/README.md) | The newest: 16 larger programs. Is the server better when it uses Delphi and not Free Pascal? |
| [replication](replication/README.md) | 20 programs. How much of the help is only the access to Delphi? |
| [improvement](improvement/README.md) | The first: 10 small programs, against no server and against the version before |

`blind/` holds the 46 programs of these three studies, and `stress/` the short snippets that measure the warnings of `analyze`.

## Earlier studies

Some of these used other models. Each page names its own, and stays as it was written.

| Folder | Question |
|---|---|
| [registration](registration/README.md) | Does it work on a program with screens and a database that somebody else wrote? |
| [results](results/README.md) | How often do 100 migrations of six projects succeed? |
| [models](models/README.md) | Do 10 hard cases and a real library work, with and without the server? |
| [abbrevia](abbrevia/README.md), [turbopack](turbopack/README.md) | What is broken in four real libraries, and does a patch correct it? |
| `cases/`, `hard/`, `hidden/` | The first 20 cases and their hidden tests |
| [retrieval](retrieval/README.md) | Is semantic search better than words? No |

## Tools

- `delphi_build.py` builds a folder of projects in Delphi with nobody at the keyboard, also in the Community Edition.
- `harness.py`, `run.py` and `models/cases.py` prepare, run and grade the older studies. `improvement/migrate.py` does it for the newer.
- `charts.py` draws every chart from the result files, so that they cannot disagree with the data.
