# The evidence, and where it is

Every number in this repository comes from a script and a result file in one of these folders. The compiler and a hidden test decide,
and no person or model gives points. `python evals/check_all.py` checks all that needs only Python, Git and Free Pascal.

## Read these first

| Folder | Question |
|---|---|
| [replication](replication/README.md) | Does the server help with 20 more programs and two models, and how much is only the access to Delphi? |
| [improvement](improvement/README.md) | The study before it: 10 programs, against no server and against the version before |
| [registration](registration/README.md) | Does it work on a program with screens and a database that somebody else wrote? |

`blind/` holds the 30 programs of the first two, and `stress/` the short snippets that measure the warnings of `analyze`.

## Earlier studies

| Folder | Question |
|---|---|
| [results](results/README.md) | How often does Claude Sonnet 5.6 succeed, in 100 migrations? |
| [models](models/README.md) | And smaller models? |
| [abbrevia](abbrevia/README.md), [turbopack](turbopack/README.md) | What is broken in four real libraries, and does a patch correct it? |
| `cases/`, `hard/`, `hidden/` | The first 20 cases and their hidden tests |
| `retrieval/` | Is semantic search better than words? [No](../docs/report.md#the-question-about-rag) |

## Tools

- `delphi_build.py` builds a folder of projects in Delphi with nobody at the keyboard, also in the Community Edition.
- `harness.py`, `run.py` and `models/cases.py` prepare, run and grade the older studies. `improvement/migrate.py` does it for the newer.
- `charts.py` draws every chart from the result files, so that they cannot disagree with the data.
