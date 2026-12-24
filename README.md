# delphi-migration-helper

**Your Delphi 7 code compiles in Delphi 13. Nobody can log in anymore.**

![The demo shop refuses the right password before the migration, and works after it](docs/charts/story.svg)

A `string` in Delphi 13 holds two bytes per letter, and the old password check still counts one. The compiler
says nothing. This project helps Claude Code find and fix bugs like that, and tests the result by **running the
program**, not just building it.

## Does it work?

![Four migrations of each project, tested in Delphi 13](docs/charts/overview.svg)

- **Claude can do it, but not every time.** You still need tests.
- **"It compiles" is not enough, and one compiler is not enough.** 6 of the 7 failed runs, small cases included,
  had passed every test in Free Pascal. Only Delphi showed the problem.
- **Our server did not raise the score.** With it 47 of 50 runs passed, without it 46 of 50. What it gives you is
  a warning about known traps, and a trail of changes that you can review and undo.

**A real program, written by somebody else:** login, registration, search and an SQLite database. As it was, it does
not build in Delphi 13, and with only the build errors fixed it closes at the start. Claude migrated it four times.
None built at first, all for the same line. After one round of compiler messages, **all 4 passed the 20 checks on
the real screens**, with and without our server. [What broke, and how we tested it](evals/registration/README.md).

The tests were hidden from Claude, and the rules were written before the runs.
[All results, costs and failures](evals/results/README.md).

## How it works

```mermaid
flowchart LR
    A[Old unit] --> B[Find risky lines] --> C[Propose a change] --> D{You approve?}
    D -- yes --> E[Commit] --> F[Test Win32 and Win64]
    D -- no --> C
    F -- fails --> G[Undo] --> C
    F -- passes --> H[Confirm in Delphi]
```

| Tool | What it does |
|---|---|
| `analyze` | Points at lines that Unicode, 64-bit or changed types may break |
| `search` | Looks for words in your documents and code |
| `propose` | Shows the change before anything is touched |
| `apply` | Asks you, then commits on the `delphi-migration` branch |
| `test` | Builds and runs your tests with Free Pascal, and lists the risks that remain |
| `undo` | Takes one change back |

## Try it

You need Python 3.10+, Git, and Free Pascal 3.2.2 for the tests. Your project must be a Git repository with no
uncommitted changes. Clone this repository, then:

**1. See the state of your project.** This does not change your code, but it builds and runs your tests, so use it
on code you trust. Add `--no-run` to skip them. From the folder `src` of this repository:

```
python -m delphi_migration_helper.report C:/path/to/project
```

![Module report before and after a migration](docs/charts/modules.svg)

**2. Migrate with Claude Code.** Create `.mcp.json` in the folder of your Delphi project:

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

Then ask, for example: *Migrate src/MenuAcoes.pas to Delphi 13.*

<details>
<summary><code>apply</code> refuses to run?</summary>

It asks for approval through MCP elicitation, so that the answer comes from you and not from the model. If your
client does not show the question, it refuses. That happened in the Claude desktop app in December 2026. You can add
`"--approval", "client"` to `args` to rely on the client's own permission prompt. Do not combine that with a rule
that always allows `apply`.
</details>

## Limits

- `analyze` misses things. An empty list does not mean the unit is safe.
- The shop and the small cases were written for this repository. The rest is public code, which the
  model may remember.
- Four runs per project show that it can work, not how often it will.
- BDE and third-party components are reported, never migrated. Delphi 12 was not tested.

Always finish in Delphi, with your own data.

## More

| Page | What is in it |
|---|---|
| [Results](evals/results/README.md) | Every run, why some failed, and how to repeat them |
| [Smaller models](evals/models/README.md) | Haiku does small cases, but none of its 9 zip library migrations worked in Delphi |
| [Registration system](evals/registration/README.md) | A program written by somebody else, tested through its windows |
| [Demo shop](demo/README.md) | The program in the pictures, before and after |
| [Abbrevia](evals/abbrevia/README.md), [TurboPack](evals/turbopack/README.md) | What is broken in the libraries, and our patches |
| [Report by system](docs/relatorio-sistemas.md), [full report](docs/relatorio.md) | In Portuguese |

To check this repository: `python evals/check_all.py`. It takes two or three minutes.

## Credits and license

Some ideas come from [claude-delphi](https://github.com/gsut/claude-delphi) (MIT) and its author's
[article](https://medium.com/@gokhan.sut_29411/the-empty-twin-rows-using-claude-code-on-a-legacy-delphi-code-base-9d0f7fbd723a),
and the method for SysTools from [RepoMod-Bench](https://arxiv.org/abs/2602.22518). No code was copied.
The libraries tested are [Abbrevia](https://sourceforge.net/projects/tpabbrevia/) and TurboPack's
[SysTools](https://github.com/TurboPack/SysTools), [PowerPDF](https://github.com/TurboPack/PowerPDF) and
[LockBox3](https://github.com/TurboPack/LockBox3). Their code is not here, only our patches.

[MIT](LICENSE), except `evals/turbopack/powerpdf.patch` (LGPL) and `evals/turbopack/systools.patch` (MPL 1.1).
Independent project, not affiliated with or endorsed by Embarcadero.
