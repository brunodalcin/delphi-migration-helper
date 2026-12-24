# delphi-migration-helper

**Your Delphi 7 code compiles in Delphi 13. Nobody can log in anymore.**

![The demo shop refuses the right password before the migration, and works after it](docs/charts/story.svg)

A `string` in Delphi 13 holds two bytes per letter, and the old password check still counts one. The compiler
says nothing. So the question is not whether AI can make old Delphi code compile. **It is how you know that the
program still works.**

This repository answers that with evidence: tools for Claude Code to migrate Delphi 7 code, and tests that **run the
migrated code** in Delphi 13. They use the windows when there are any, and compare the files and data that it writes.

## What we found

**We had Claude migrate Delphi code 104 times and ran every result in Delphi 13.**

| | Migrations |
|---|---|
| Worked at the first build | 93 |
| Did not build, and **all worked** after Claude read Delphi's messages once | 9 of 9 |
| Built without an error and **gave wrong results** | 2 |

80 of the 104 are small cases. These are the whole projects:

![Four migrations of each project, tested in Delphi 13](docs/charts/overview.svg)

- **Let the agent see Delphi's own messages.** That one round fixed every migration that Delphi refused. In these runs
  we passed the messages by hand. Now the server does it, with the tool `build`.
- **Then run the program.** For the last two, no compiler gave a message. One crashes, the other writes `?` in place of
  Japanese text. Only a test of the behaviour finds that.
- **Free Pascal is not a substitute for Delphi.** 6 of the first 7 failures had passed every test there.

### A real program, written by somebody else

[A Delphi 7 registration system](evals/registration/README.md) with login, search and SQLite. In Delphi 13 it does not
build. With only the build errors fixed, it closes at the start. After that the right password is refused, every CPF
is invalid, and a salary of 1500 is stored as 15000000, right after "Successfully inserted.".

Claude fixed all of it in 4 of 4 migrations, each after one round of Delphi's messages. We checked 20 actions on the
real windows.

### Does the MCP server make Claude better?

**When it can build in Delphi, it did.** We migrated the registration system four more times, always with the server:

| | Worked at the first build | Minutes until it worked |
|---|---|---|
| With the tool `build` | **2 of 2** | 5.8 and 6.2 |
| Without it | 0 of 2 | 12.0 and 9.6, with a person to bring Delphi's messages |

This is one program and few runs, and we knew that Delphi reports the error that stopped the others.

**The other tools did not raise the score.** In the first 100 runs, before `build`, 47 of 50 passed with the server and
46 of 50 without it. Claude Sonnet finds most traps alone. Those tools give you control: a warning about known traps, and
small changes that you approve and can undo.

The tests were hidden from Claude, and the rules were written before the runs.
[All results, costs and failures](evals/results/README.md).

## How it works

```mermaid
flowchart LR
    A[Old unit] --> B[Find risky lines] --> C[Propose a change] --> D{You approve?}
    D -- yes --> E[Commit] --> F[Test Win32 and Win64]
    D -- no --> C
    F -- fails --> G[Undo] --> C
    F -- passes --> H[Build in Delphi]
    H -- refuses --> C
    H -- builds --> I[Use the program]
```

| Tool | What it does |
|---|---|
| `analyze` | Points at lines that Unicode, 64-bit or changed types may break |
| `search` | Looks for words in your documents and code |
| `propose` | Shows the change before anything is touched |
| `apply` | Asks you, then commits on the `delphi-migration` branch |
| `test` | Builds and runs your tests with Free Pascal, and lists the risks that remain |
| `build` | Builds in your Delphi, also the Community Edition, and gives its errors and warnings to Claude |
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

## Other tools

They solve other parts of the problem, and can be used together with this.

| Tool | What it is for |
|---|---|
| [Kai](https://www.theregister.com/devops/2026/06/01/agentic-ai-arrives-for-delphi-and-c-builder/5249638), by Embarcadero, paid | An AI agent inside the Delphi IDE, which also resolves build errors |
| [Daofy](https://github.com/chinawsb/daofy) | Lets an agent compile Delphi projects and search the documentation. It can test screens, with a unit added to your program |
| [DelphiMCP](https://github.com/JavierusTk/DelphiMCP) | Controls the screens of a VCL program that you extend with its units |

Our tests use the windows from outside, so the program under test needs no change. For now they are written for each
program and are not a tool of the server.

## Limits

- `build` opens a minimized Delphi, and closes only that one. It was tried with Delphi 13 in English. It finds the
  installed libraries and the ones inside your project. Start the server with `--delphi off` to never open Delphi.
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
| [Report by system](docs/report-by-system.md), [full report](docs/report.md) | Time, cost and failures of each system, and the study of semantic search |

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
