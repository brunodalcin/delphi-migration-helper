# delphi-migration-mcp

Migrate legacy Delphi (7-2007) code to Delphi 12 with Claude Code: risk analysis,
project search and tested edits.

**Status: early version.** The MCP server works with Free Pascal on the sample system here.
It has not been tried on Delphi 12 or on a real legacy system yet.

Full write-up of the study, in Portuguese: [docs/relatorio.md](docs/relatorio.md).

Independent project, not affiliated with or endorsed by Embarcadero.

## Tools

| Tool | What it does | Changes files |
|---|---|---|
| `analyze` | Points at lines that Unicode strings or 64-bit pointers may break, and related units | No |
| `search` | Keyword search in the project's documents and code | No |
| `propose` | Prepares an edit and returns its diff | No |
| `apply` | Asks you to approve the diff, then commits it on the `delphi-migration` branch | Yes |
| `test` | Compiles units and runs test programs for Win32 and Win64 with Free Pascal | No |
| `undo` | Reverts one applied change with a new commit | Yes |

- A clean compile without a behaviour test is reported as `review by hand`, never as passed.
- Edits keep the file's encoding and line ends, and stay inside the project folder.
- `test` runs the project's own test programs on your machine. Use it on code you trust.
- `analyze` matches patterns. A unit with no findings is not proven safe.
- BDE is only reported. Other third-party components are not detected.

## Setup

Needs Python 3.10+, Git, and Free Pascal 3.2.2 for `test`. There are no Python dependencies.
Your Delphi project must be a Git repository with no uncommitted changes.

Clone this repository, then create `.mcp.json` in the folder of your Delphi project:

```json
{
  "mcpServers": {
    "delphi-migration": {
      "command": "python",
      "args": ["-m", "delphi_migration_mcp", "."],
      "env": { "PYTHONPATH": "C:/path/to/delphi-migration-mcp/src" }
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

## Development

```
python -m unittest discover -s tests
python evals/analyzer_check.py
python delphi/generate.py --check
```

The `delphi` folder has two projects that run the 20 cases in the Delphi IDE, for Win32 and
Win64. They pass with Free Pascal and have not been opened in Delphi yet. Steps, in Portuguese:
[docs/validacao-delphi.md](docs/validacao-delphi.md).

## Evaluation cases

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
Delphi: nothing here is proven on Delphi 12 yet.

## Results so far

The server completed one migration in a real Claude Code session, on the sample system. It has
not been compared with Claude alone, so there is no claim that it makes
Claude migrate better. What it adds today is process: approval, tests and undo.


| Set | Setup | Solved | Runs per case |
|---|---|---|---|
| `pilot` | Claude Opus 5.6 alone | 10/10 | 1 |
| `hard` | Claude Opus 5.6 alone | 10/10 | 1 |

No benefit from retrieval can be shown on these sets: the model alone already solves them.
In the hard set it found the decisive document in every case, usually by reading all 18.
The whole sample system is only about 36 KB, so it fits in context.

These were probe runs with subagents, one run per case, tested with Free Pascal. They do
not show that migrating a real system this way is safe.

### Does semantic search help?

Finding one decisive document among 3,000, for 20 units. Queries are the words in the code.
The table shows how often the document is in the top 10.

| Search | Same words as the code | Different words |
|---|---|---|
| Keywords (BM25) | 20/20 | 0/20 |
| Semantic | 8/20 | 1/20 |
| Hybrid | 14/20 | 1/20 |
| Keywords plus synonyms from Claude | 20/20 | 11/20 |

The rule for adopting semantic search was written before measuring it, and it was not met.
Keyword search with terms chosen by Claude did best. Limits: one small untuned model,
synthetic documents, and one set of synonyms. A larger or trained model may do better.

```
python evals/retrieval/search.py
```

For the semantic rows, install `fastembed==0.10.0` and add
`--model sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2`.
