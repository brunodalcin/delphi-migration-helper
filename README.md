# delphi-migration-helper

**Tools that help an AI move Delphi 7-2007 code to Delphi 12 or 13, and check that it still works.**

Old code often compiles in a new Delphi but gives wrong results: letters in a `string` now take two bytes (Unicode), and
memory addresses no longer fit in an `Integer` on Win64.

This MCP server is a local program that gives tools to an AI, such as Claude Code. They find risky lines, propose changes for
your approval, and build and run the result in your Delphi.

## Does it work?

**On small programs, yes.** Only one model, Claude Haiku 5.5, migrated 10 small Delphi 7 programs, 6 times each
per row. "Works" means passing a hidden test in Delphi 13 at the first build, in Win32 and Win64.

| | Works | 95% interval |
|---|---|---|
| Without server | 33 of 60 (55%) | 42-67% |
| Previous version | 49 of 60 (82%) | 70-89% |
| **This version** | **58 of 60 (97%)** | 89-99% |

![Results chart](docs/charts/improvement.svg)

Chance is unlikely: p = 0.00001 against no server, p = 0.002 against the previous version. Another agent wrote the
programs without seeing the server. [Rules](evals/improvement/README.md) and tests were fixed first.

- **Building is not proof.** Without the server, 12 migrations compiled but gave wrong results.
- **Free Pascal, a free compiler, is not proof.** Without the server, 52 passed there, but only 33 in Delphi.
- **The gain over the previous version comes from 2 of the 10 programs**, with Win64-only problems.
- **It is not faster or cheaper:** 4.6 minutes and $0.084 on average, against 3.3 and $0.059 without it.

**`analyze` misses things.** It found 49 of 80 proven traps (36 before), but only 10 of 22 Win64-only traps (11 before). It gave 9
false alarms on 40 correct pieces of code. An earlier attempt failed our own pass rule.

Older runs, with Claude Sonnet 5.6:

- [100 migrations](evals/results/README.md) before `build` existed: 47 of 50 worked with the server, 46 of 50 without. They
  took 174 and 224 minutes, which is not evidence of speed (p = 0.32).
- [A real program](evals/registration/README.md) with a database: 2 of 2 worked with `build`, 0 of 2 without.

## Install

You need Windows and Python 3.10+. `build` needs Delphi, also the free Community Edition. `test` needs
[Free Pascal](https://www.freepascal.org/) 3.2.2 for Win32 and Win64. `apply` and `undo` need Git. We tried only English
Delphi 13, not Delphi 12.

1. Get the server (no packages needed):

   ```
   git clone https://github.com/brunodalcin/delphi-migration-helper.git C:/tools/delphi-migration-helper
   ```

2. Create `.mcp.json` in **your Delphi project** folder:

   ```json
   {
     "mcpServers": {
       "delphi-migration-helper": {
         "command": "python",
         "args": ["-m", "delphi_migration_helper", "."],
         "env": {"PYTHONPATH": "C:/tools/delphi-migration-helper/src"}
       }
     }
   }
   ```

3. Start Claude Code there and accept the server. In other MCP clients, replace `"."` with the full project path.

Options for `args`:

- `"--delphi", "C:/path/to/bds.exe"` chooses a Delphi, instead of the newest.
- `"--delphi", "off"` never opens Delphi, and removes `build`.
- `"--fpc", "C:/path/to/fpc.exe"` chooses a Free Pascal. By default, `FPC`, `PATH` and `C:/FPC` are tried.
- `"--approval", "client"` makes the client, not the server, ask you before `apply`.

If `apply` refuses to run, your client may not show the server's question, like the Claude desktop app in December 2026. Use
this last option, but do not always allow `apply`, or nobody asks you.

## Use

Ask, for example: *Migrate src/Orders.pas to Delphi 13.* The AI should then:

1. `analyze` the project, then each unit to change.
2. `search` for file formats that must not change.
3. Change code with `propose` and `apply`, or directly.
4. `test`, and read `risks_left`: known traps that may remain.
5. `build` the main program, then a test program with `run`.

| Tool | Use and parameters |
|---|---|
| `analyze` | Finds and explains risky lines. No parameters: all units. `file`: one unit. `routine`, with `file`: its uses |
| `search` | Finds words, not meaning, in code and documents. `query`: synonyms |
| `propose` | Returns a diff, changes no file, cannot create files. `summary`: commit message. `edits`: `file`, `old_text` (must occur once), `new_text` |
| `apply` | Asks you, then commits a `proposal` on the Git branch `delphi-migration`. Refuses if uncommitted changes exist |
| `test` | Compiles with Free Pascal. `units`: only compiled. `tests`: `.dpr` programs, also run |
| `build` | Returns your Delphi's errors and warnings. `files`: a `.dpr` or `.pas` units. `target`: `win32`, `win64` or `both` (default). `run`: also run |
| `undo` | Reverts one applied `change` with a new commit |

- **Test programs** are console programs that exit with code 0 only when all is right. `build` requires
  `{$APPTYPE CONSOLE}`. They run in an empty folder, for at most 60 seconds.
- **`test` answers** `passed`, `failed` or `review by hand`: no test ran, or Free Pascal cannot show a remaining trap.
- **`build` answers** `refused` (does not compile), `built` (compiles, not run), or `passed` or `failed` after `run`.
- For a [longer method](.claude/skills/delphi-migration/SKILL.md), copy that Claude Code skill to your project.

**Report without an AI:** in the clone's `src` folder, run `python -m delphi_migration_helper.report C:/path/to/project`.
It shows which modules pass, fail or have no test in Free Pascal. `--no-run` only builds the tests.

## Limits

- **`test`, `build` with `run`, and the report run your programs.** Use them on code you trust.
- `build` opens and closes its own minimized Delphi. It takes up to 10 minutes and writes nothing in your project.
- `build` does not run programs with windows, and Free Pascal cannot compile them. Try them yourself.
- With 32-bit DLLs, build only for `win32`.
- The BDE (old Borland database engine) and third-party components are not migrated.

Always finish in Delphi, with your own data.

## Read more

- **Repeat our checks:** `python evals/check_all.py` needs Git and Free Pascal. See the
  [new study](evals/improvement/README.md) and [older one](evals/results/README.md), which uses your Claude plan.
- **Older results:** [smaller models](evals/models/README.md), [full report](docs/report.md), [demo shop](demo/README.md).
- **Our patches:** [Abbrevia](evals/abbrevia/README.md), [TurboPack](evals/turbopack/README.md).

## Credits and license

Ideas: [claude-delphi](https://github.com/gsut/claude-delphi) (MIT), an
[article](https://medium.com/@gokhan.sut_29411/the-empty-twin-rows-using-claude-code-on-a-legacy-delphi-code-base-9d0f7fbd723a)
and [RepoMod-Bench](https://arxiv.org/abs/2602.22518).

[MIT](LICENSE), except `evals/turbopack/powerpdf.patch` (LGPL) and `evals/turbopack/systools.patch` (MPL 1.1).
Not affiliated with Embarcadero.
