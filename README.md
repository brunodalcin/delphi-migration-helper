# delphi-migration-helper

[![checks](https://github.com/brunodalcin/delphi-migration-helper/actions/workflows/checks.yml/badge.svg)](https://github.com/brunodalcin/delphi-migration-helper/actions/workflows/checks.yml)

**Tools that help an AI move Delphi 7-2007 code to Delphi 12 or 13, and check that it still works.**

Old code often compiles in a new Delphi and then gives wrong results. This line writes a name to a file:

```pascal
Stream.WriteBuffer(Customer[1], Length(Customer));   // Customer = 'Maria'
```

| | Bytes in the file | |
|---|---|---|
| Delphi 7 | `4D 61 72 69 61` | `Maria` |
| Delphi 13 | `4D 00 61 00 72` | Half of the name, with no error and no warning |

A letter now takes two bytes (Unicode). And on Win64, a memory address no longer fits in an `Integer`.

This MCP server is a local program that gives tools to an AI, such as Claude Code. They find such lines and say how to
correct them, propose changes for your approval, and build and run the result in your Delphi.

## Does it work?

**It probably helps a small model, mostly because the AI can build and run its work in your real Delphi.**

![Bar chart: 93% of migrations work with the server, 64% without it](docs/charts/haiku.svg)

*Old programs moved to Delphi 13 by Claude Haiku 5.5. The AI did not see the test that decides.*

- **Three studies with Claude Haiku 5.5, 46 programs:** 123 of 132 migrations work with the server, 84 of 132 without it.
- **Not a full proof:** only the first study met, alone, the rule that we fixed before it. In the newest it was 31 against 26 of 32 (p = 0.25).
- **Most of the help is `build`.** With that tool alone it was 68 of 72, and 65 of 72 with the whole server. That is no real difference.
- **`analyze` misses traps.** In the newest programs it warned about 63 of 79 units with a problem, and about 4 of 121 without one.
- **We measure with Haiku 5.5,** and these results are only about it. We do not claim the same gain for other models.

Claude wrote the programs too, and they are made up. [Rules, data and limits](evals/delphi-first/README.md).

## Install

You need Windows, Python 3.10+ and Git. To build, you need Delphi; the free Community Edition is enough. Without it,
the server uses [Free Pascal](https://www.freepascal.org/) 3.2.2 for Win32 and Win64. We tried only the English Delphi 13, not Delphi 12.

```
pip install git+https://github.com/brunodalcin/delphi-migration-helper.git
cd C:/path/to/your/delphi/project
claude mcp add --scope project delphi-migration-helper -- python -m delphi_migration_helper .
```

Then start Claude Code there and accept the server. In other MCP clients, the command is
`python -m delphi_migration_helper C:/path/to/your/delphi/project`. It takes these options:

- `--delphi C:/path/to/bds.exe` chooses a Delphi, instead of the newest. `--delphi off` never opens it, and uses Free Pascal.
- `--fpc C:/path/to/fpc.exe` chooses a Free Pascal. By default, `FPC`, `PATH` and `C:/FPC` are tried.
- `--codepage 1251` is for old files from another country. By default, it is the one of your Windows.
- `--approval client` lets the client, not the server, ask you before `apply`. Use it if `apply` refuses to run: some clients, like
  the Claude desktop app in December 2026, do not show the server's question. Do not always allow `apply`, or nobody asks you.

## Use

Ask, for example: *Migrate src/Orders.pas to Delphi 13.* The AI then has these tools:

| Tool | What it does |
|---|---|
| `analyze` | Finds risky lines, and says why and how to correct them. For all units, one unit, or every use of one routine |
| `search` | Finds words in code and documents, such as a file format that must not change |
| `propose` | Shows a change as a diff, and changes nothing |
| `apply` | Asks you, then commits the change on the Git branch `delphi-migration` |
| `undo` | Reverts one change with a new commit |
| `build` | With Delphi: builds for Win32 and Win64, and with `run` also runs a console program |
| `test` | Without Delphi: compiles with Free Pascal and runs your test programs. Only a first filter |

- **A test program** is a console program (`{$APPTYPE CONSOLE}`) that ends with exit code 0 only when all is right. It runs in an empty
  folder, for at most 60 seconds.
- **`test` answers** `passed`, `failed` or `review by hand`: no test ran, or a trap is left that Free Pascal cannot show.
- **`build` answers** `refused` (does not compile), `built` (not run), `passed` or `failed`.
- The AI sees only one of the two. Both list the known traps that are left, as `risks_left`.
- For a [longer method](.claude/skills/delphi-migration/SKILL.md), copy that Claude Code skill to your project.

**Without an AI:** `delphi-migration-report C:/path/to/project` shows which modules pass, fail or have no test in Free Pascal. `--no-run`
only builds the tests.

## Limits

- **`test`, `build` with `run`, and the report run your programs.** Use them on code you trust.
- `build` opens and closes its own minimized Delphi. It takes up to 10 minutes and writes nothing in your project.
- Programs with windows are built but not run, and Free Pascal cannot compile them. Try them yourself.
- With 32-bit DLLs, build only for `win32`.
- The BDE (old Borland database engine) and third-party components are not migrated.

Always finish in Delphi, with your own data.

## Read more

- [What we tested, and what we learned](docs/report.md): all studies on one page, also what did not work.
- [Demo](demo/README.md): a small shop with screens, before and after.
- [A real system from 2001](https://github.com/brunodalcin/WBS/blob/master/MIGRATION.md), made for internet cafés in Delphi 5 and now
  running in Delphi 13. Only recompiled, 377 of 524 results stay the same. Migrated, all 524 do. The BDE part was done apart from the server.
- [Patches](evals/turbopack/README.md) for SysTools and PowerPDF, which compile in Delphi 13 and give wrong results.
- `python evals/check_all.py` repeats our checks. It needs only Python, Git and Free Pascal.

**How this was made:** with Claude Code. Claude wrote most of the code, the tests and the texts, and other Claude sessions wrote the test
programs without seeing the server. The results come from Delphi and hidden tests, and not from the opinion of a model.

## Credits and license

Ideas: [claude-delphi](https://github.com/gsut/claude-delphi) (MIT), an
[article](https://medium.com/@gokhan.sut_29411/the-empty-twin-rows-using-claude-code-on-a-legacy-delphi-code-base-9d0f7fbd723a)
and [RepoMod-Bench](https://arxiv.org/abs/2602.22518).

[MIT](LICENSE), except `evals/turbopack/powerpdf.patch` (LGPL) and `evals/turbopack/systools.patch` (MPL 1.1).
Not affiliated with Embarcadero.
