# delphi-migration-helper

**Your Delphi 7 code compiles in Delphi 13. Nobody can log in anymore.**

That happened to the demo shop in this repository. It built for Win32 and Win64, and then refused the
right password, because a `string` now holds two bytes per letter and the old checksum was still counting
one. The compiler had nothing to say about it.

This project helps Claude Code find and fix that kind of bug, and it checks the result by running the
program instead of trusting the build.

![Sonnet before and after, by project](docs/charts/sonnet.svg)

## Can Claude Sonnet migrate Delphi code?

Yes, all six projects we tried. It does not get there on every run, so you still need tests.

| Project | What it is | What was wrong |
|---|---|---|
| 20 small cases | One trap each, some hidden in a 40-unit system | Cut pointers, wrong file formats |
| Abbrevia 3.05 | Zip library from the Delphi 7 days, 11 core units | Does not build for Win64 |
| PowerPDF | PDF library, already "updated" by its maintainers | Text runs past the margin, Japanese turns into `?` |
| SysTools | Utility library, also "updated" | E-mail attachments and text search are broken |
| LockBox3 | Encryption library in good health | Nothing. We wanted to see if Sonnet would break it |
| Mercadinho | Small shop with login, list and sale screens | Login fails, half the products are missing |

Sonnet never saw the tests. They compare what the migrated code writes with files made by Python, or with
published values. We built the results in Delphi 13 and ran each project four times:

- **93 of 100 runs passed every check at the first build.** (Each small case counts as a run here.)
- **5 did not build in Delphi**, although they passed everything in Free Pascal. Four were SysTools. We gave
  Sonnet the error message and nothing else, and all 5 then passed every check.
- **2 built and gave wrong results.** One Abbrevia run kept a list type that Delphi changed, and crashes. One
  PowerPDF run writes Japanese correctly only on a Japanese Windows.

The runs with and without our server scored about the same: 47 of 50 with it and 46 of 50 without. So what is
the server for? It leaves a trail you can review and undo, and it warns about traps that tests can miss.

### And a smaller model?

Not for the big jobs. Claude Haiku 5.5 migrated Abbrevia nine times. All nine passed every check in Free Pascal, and
none did in Delphi 13. Eight of them do not even build for both Win32 and Win64.

### How long did it take?

![Time with and without the server](docs/charts/time.svg)

The 50 runs with the server took 174 minutes, and the 50 without it 224. Abbrevia and LockBox3 account for the
difference, with two runs each side, and the cost was the same: about $31.

## Where the server makes a difference

![Haiku with and without the warning](docs/charts/risks.svg)

Haiku had a habit: fix the unit you name, and leave the other two that share the
same pointer. So `test` now lists the risky lines that are still there, also in related units. On that
case, Haiku went from 10 of 20 with the old server, and 14 of 20 with none, to 20 of 20.

This is one kind of bug, and we built the warning after watching it happen. Over the whole set of 10
cases, Haiku scores about the same with the server (29 of 30) and without it (28 of 30).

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

## The six tools

| Tool | What it does | Changes files |
|---|---|---|
| `analyze` | Points at lines that Unicode, 64-bit pointers or changed list types may break, and shows who uses each routine | No |
| `search` | Looks for words in your documents and code | No |
| `propose` | Prepares an edit and shows the diff | No |
| `apply` | Asks you, then commits the change on the `delphi-migration` branch | Yes |
| `test` | Builds and runs your tests for Win32 and Win64 with Free Pascal. Lists new warnings and the risks that remain | No |
| `undo` | Takes one change back with a new commit | Yes |

Good to know:

- If a unit builds but no test covers it, the answer is `review by hand`. It never says "passed".
- File encoding and line ends stay as they were.
- `test` runs your project's test programs on your machine. Use it on code you trust.
- `analyze` looks for patterns. It misses things, and an empty list does not mean the unit is safe.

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

## See the state of a whole project

```
python -m delphi_migration_helper.report C:/path/to/project
```

![Module report before and after migration](docs/charts/modules.svg)

Each module gets one state: passed, failed, compile error, blocked by another module, untested, or "check in
Delphi" when Free Pascal cannot decide. It also compares each `.dfm` with its unit and lists missing components and
events. Your tests are the `.dpr` programs in `test`, `tests`, `teste` or `testes`; they exit with 0 when all is
well. `--json` and `--markdown` save the report, `--baseline` fails only when something got worse, and `--no-run`
skips the tests.

## A program with screens

| Before: the right password is refused | After: the product list |
|---|---|
| ![Login refused](docs/images/mercadinho-before.png) | ![Product list](docs/images/mercadinho-list.png) |

These pictures come from the first migration of the [demo](demo/README.md), done with the server. A test program
opens the real screens in Delphi 13, types and clicks. The original passes 3 of 24 scenarios and that migration 24.

## What we do not know

- **Free Pascal is a stand-in.** 6 of the 7 runs that failed in Delphi had passed everything in Free Pascal. `test` now
  [warns about the causes we found](evals/results/README.md#can-free-pascal-warn-about-these-failures), but always
  finish in Delphi.
- **Four runs per project.** Enough to show that Sonnet can do it, not how often it will.
- **Most of this is small.** The largest job was the core of a 28,000-line library. The shop and the 20 cases were
  written for this repository.
- **The models may remember these libraries,** since they are public.
- **BDE and third-party components** are only reported, never migrated.
- **Delphi 12 was not tested.** The Delphi results come from Delphi 13, except for the Haiku chart, which is Free Pascal.

Before you ship a migrated system, test it with your own data.

## More results

| Study | In one line |
|---|---|
| [Every project with Sonnet](evals/results/README.md) | Rules, scores and costs of the runs above |
| [Smaller models](evals/models/README.md) | Haiku and Sonnet with and without the server, and runs we threw away |
| [Report by system, in Portuguese](docs/relatorio-sistemas.md) | What worked and how long it took, with and without the server |
| [Abbrevia](evals/abbrevia/README.md) | How it is judged, and what is broken in the original |
| [TurboPack libraries](evals/turbopack/README.md) | What is broken in PowerPDF and SysTools, and our patches |
| [Full report, in Portuguese](docs/relatorio.md) | The whole story, with semantic search (it did not help) and the analyzer stress test |

## Run it yourself

```
python evals/check_all.py
```

This checks the cases, the server and the report. It needs Python, Git and Free Pascal, and takes two or three minutes.
To repeat the migrations, which use your Claude plan:

```
python evals/turbopack/sources.py .cache/turbopack
python evals/harness.py run C:/some/folder
python evals/harness.py grade C:/some/folder
python evals/harness.py delphi C:/some/folder C:/delphi/projects
python evals/delphi_build.py C:/delphi/projects/code
python evals/delphi_build.py C:/delphi/projects/screens
python evals/harness.py judge C:/some/folder C:/delphi/projects
```

`delphi_build.py` opens Delphi, builds everything, and closes it, with no clicks. It works in the Community Edition,
which only builds inside the IDE. While it runs, a Delphi window is on the screen. Abbrevia has to be [prepared first](evals/abbrevia/README.md).

| Folder | What is in it |
|---|---|
| `src/`, `tests/` | The server, the module report, and their tests |
| `evals/` | The harness, the cases, the hidden tests and the results |
| `demo/` | The shop with screens |
| `delphi/` | The 20 cases as Delphi projects |
| `docs/` | Report, decisions and charts |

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
