# How to make this MCP server better: what the primary sources say

Read on 24 December 2026, against the server at commit `93f4b3c`. Every rule has its source next to it.
**[Measured]** means we counted it in this repository. **[Inference]** means no source says it.

**Status:** most of this was applied after it was written, and the result was measured in
[evals/improvement](../../evals/improvement/README.md). The text below describes the server before that.

## Short answer

1. **Our tests do not load the tools the way users get them.** Fix this before trusting any new result.
2. The tool descriptions are too short, and no parameter except `target` has a description.
3. `analyze` puts nothing first. Useful warnings sit among repeated text and lists of callers.
4. The server does not speak the current MCP revision. Claude Code still accepts it, and changing it should not raise success **[Inference]**.
5. The time gain, 224 against 174 minutes, is not evidence. The same runs show 33% more turns and the same price.

## 1. What our own data says first

**[Measured]** from `evals/results/freepascal.json`, `evals/models/*.json`, and by running `analyze` on local copies.

| Question | Answer |
|---|---|
| Is the time gain real? | 50.5 minutes less in total. Abbrevia and LockBox3 alone give 56.9. By task, p = 0.32 (sign-flip test, 25 tasks) |
| What else changed for Sonnet? | Turns: 1,172 with the server, 883 without; more in 24 of 25 tasks. Price: $31.27 and $31.00 |
| Is 47/50 against 46/50 a gain? | No. One-sided Fisher p = 0.50 |
| Does Haiku skip `analyze`? | Seldom in small cases: 98 of 100 runs called it, and 2 called no tool. In Abbrevia, only 3 of 6 did |
| Is `apply` rare? | Haiku, small cases: 17 of 100 runs. Sonnet, small set: 5 of 30. Sonnet, 25 tasks: 38 of 50 |
| How large is `analyze`? | 28,603 characters for `uTPLb_OpenSSL.pas`, 46% of it repeated `why`, `source` and `kind`. 46,950 for `SysTools_TLB.pas`, with 0 findings and 94% of it callers |

So "small models skip `analyze`" is true for **large projects**, where the model must choose the unit. In the small
cases the problem is that it reads a warning and does not act on it.

## 2. What the sources say, and where this server stands

### Tool descriptions: the largest gap

- Detailed descriptions are "by far the most important factor in tool performance". They should say what the tool does,
  when to use it and when not, what each parameter means, and its limits, in at least 3-4 sentences
  ([Define tools](https://platform.claude.com/docs/en/agents-and-tools/tool-use/define-tools)).
- Even small changes to descriptions can give large gains
  ([Writing tools for agents](https://www.anthropic.com/engineering/writing-tools-for-agents)).
- Examples of input raised accuracy from 72% to 90% on complex parameters, in Anthropic's own tests
  ([Advanced tool use](https://www.anthropic.com/engineering/advanced-tool-use)). `input_examples` is a field of the
  Claude API. The [MCP tool definition](https://modelcontextprotocol.io/specification/2026-07-28/server/tools) does not
  list it, so here an example has to go in the description **[Inference]**.
- **Here:** `search` has 88 characters, `propose` 112 and `undo` 44. None says when *not* to use it. `units` and `tests`
  do not say that they take paths from the project folder.

### Server instructions, and tools that load late

- By default Claude Code shows only tool **names** and server instructions at the start, and loads the rest by search.
  Instructions should say what kind of task the tools are for and when to look for them
  ([Claude Code, MCP](https://code.claude.com/docs/en/mcp#scale-with-mcp-tool-search)).
- **Limits:** 4,096 characters for instructions and for a tool that loads at the start; 16,384 for a tool loaded by
  search. Before v2.1.296 the shorter limit was 2,048
  ([same page](https://code.claude.com/docs/en/mcp#for-mcp-server-authors)).
- A tool can ask to load at the start with `_meta["anthropic/alwaysLoad"]: true`
  ([same page](https://code.claude.com/docs/en/mcp#per-tool-alwaysload)). The API docs advise this for the 3-5 most used
  tools, and say that search fits badly with fewer than 10 tools
  ([Tool search](https://platform.claude.com/docs/en/agents-and-tools/tool-use/tool-search-tool)).
- **Here:** the instructions are well under both limits. No tool sets `alwaysLoad`, so by the docs a user's model starts
  with names only, ending in `test` or `build`. We did not observe this in a session.
- **Our harness hides this.** `evals/models/cases.py` starts Claude with `--tools Bash,Read,Edit,Write,Glob,Grep`. Leaving
  `ToolSearch` out of `--tools` makes MCP tools load at the start
  ([Claude Code, MCP](https://code.claude.com/docs/en/mcp#configure-tool-search)). Users have an extra step that we never
  measured. An eval should work roughly like the real product
  ([Demystifying evals](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents)).

### Size and shape of answers

- Claude Code warns above 10,000 tokens. Above 25,000 tokens or 50,000 characters it saves the answer to a file and gives
  the model only the path ([Claude Code, MCP](https://code.claude.com/docs/en/mcp#mcp-output-limits-and-warnings)).
- Return only high-signal fields, use filters and sensible limits, and when you cut, say how to get the rest. No format
  wins everywhere: test JSON against Markdown
  ([Writing tools for agents](https://www.anthropic.com/engineering/writing-tools-for-agents)).
- **Here:** `SysTools_TLB.pas` is 3,000 characters from being replaced by a path. `more` and `not_listed` are good. The
  order is not: `findings` go by line number, so a fatal `list-type` can come after many mild ones. `search` returns up to
  eight blocks of 30 lines.

### Errors

- Errors in the input belong in the result with `isError: true`, so that the model can correct itself
  ([MCP, Tools](https://modelcontextprotocol.io/specification/2026-07-28/server/tools#error-handling)). They should name a
  specific next step ([Writing tools for agents](https://www.anthropic.com/engineering/writing-tools-for-agents)).
- **Here:** the mechanism is right. Some messages stop too early: `File not found: X` does not offer similar names, and
  "it occurs 0 times" does not show the nearest text. Once a model has used `Edit`, `apply` refuses with "Commit or stash
  them first". That pushes it further away from `apply` **[Inference]**.

### Smaller points

- **Structured output:** `outputSchema` is optional. With it, results **must** match, and a text copy should stay
  ([MCP, Tools](https://modelcontextprotocol.io/specification/2026-07-28/server/tools#structured-content)). It is missing here.
  We found no source that says it helps the model, so it has low priority **[Inference]**.
- **Annotations:** `destructiveHint` and `openWorldHint` are **true** when left out
  ([MCP schema](https://modelcontextprotocol.io/specification/2026-07-28/schema#toolannotations)). Ours are mostly right;
  `openWorldHint: false` is missing everywhere.
- **Progress** is optional ([MCP, Progress](https://modelcontextprotocol.io/specification/2026-07-28/basic/patterns/progress)), and we
  send none. Claude Code stops a silent stdio call after 30 minutes. After 2 it moves the call to the background, but not with
  `claude -p` ([Claude Code, MCP](https://code.claude.com/docs/en/mcp#time-limits-on-mcp-tool-calls)).
- **Pagination** covers only the `list` methods, not tool answers
  ([MCP, Pagination](https://modelcontextprotocol.io/specification/2026-07-28/server/utilities/pagination)). Seven tools need none.
- **Prompts and resources:** the **user** types a prompt as a `/` command and can mention a resource
  with `@`; Claude can also list and read resources with a tool
  ([Claude Code, MCP](https://code.claude.com/docs/en/mcp#use-mcp-prompts-as-commands)). Neither makes a model call `analyze`
  by itself **[Inference]**.
- **Hooks do.** After each `Edit` or `Write`, Claude Code can call an MCP tool with the edited path and give the model the
  answer, if the tool returns one JSON object in the hook format ([Hooks](https://code.claude.com/docs/en/hooks#mcp-tool-hook-fields)).

### Protocol version

- The current revision is **2026-07-28** ([Versioning](https://modelcontextprotocol.io/specification/versioning)). It
  removes `initialize` and `ping`, requires `server/discover`, and replaces questions sent by the server with
  `input_required` results ([Changes](https://modelcontextprotocol.io/specification/2026-07-28/changelog)).
- **Here:** 2025-06-18 is the newest. Claude Code still uses the old handshake for such servers
  ([Claude Code, MCP](https://code.claude.com/docs/en/mcp#mcp-client-runtimes)), but a client that only knows the new
  revision fails ([Compatibility](https://modelcontextprotocol.io/specification/2026-07-28/basic/versioning#compatibility-matrix)).
  The question that `apply` asks (`elicitation/create`) has to be rewritten for the new revision.

## 3. What makes a claimed gain credible

| Rule | Source | Here |
|---|---|---|
| Keep a held-out set, so you do not fit the tool to the test | [Writing tools](https://www.anthropic.com/engineering/writing-tools-for-agents) | h04 and Abbrevia shaped `risks_left`: they cannot prove it. `evals/improvement` fixes this |
| Compare the same tasks in pairs; report difference, error, interval | [Statistical approach](https://www.anthropic.com/research/statistical-approach-to-model-evals), [paper](https://arxiv.org/abs/2411.00640) | Report "tasks better / worse / equal", never only totals |
| Repeat each task, average per task, and treat related runs as a cluster | [same](https://www.anthropic.com/research/statistical-approach-to-model-evals) | 20 runs of h04 are one task, not 20 |
| Work out the needed size before running | [same](https://www.anthropic.com/research/statistical-approach-to-model-evals) | See below |
| 20-50 tasks from real failures are a good start; near 100% a set shows no improvement | [Demystifying evals](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents) | Sonnet is at 93 of 100. Use Haiku or harder tasks |
| Also test where the tool should stay quiet | [same](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents) | Keep healthy units, as LockBox3 |
| Grade the result, not the path; read transcripts; start each run clean | [same](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents) | Already done, except that transcripts are not published |
| Record time, tool calls, tokens and tool errors | [Writing tools](https://www.anthropic.com/engineering/writing-tools-for-agents) | Input tokens and tool errors are missing in `evals/harness.py` |
| Show how often *all* k runs pass (pass^k) | [τ-bench](https://arxiv.org/abs/2406.12045) | Fits a migration, where one silent error is enough to fail |
| Same machine, limits and load; doubt gaps under 3 points | [Infrastructure noise](https://www.anthropic.com/engineering/infrastructure-noise) | Minutes are the weakest measure: parallel runs share the machine. Alternate the arms |

**Size [Measured, our calculation]:** independent runs per arm for 80% power at p < 0.05, two-sided. From 92% to 94%: about
2,550. From 92% to 98%: 206. From 70% to 90%: 62. From 50% to 80%: 38. Repeats of one task count for less. The planned 40
Haiku runs per arm (10 programs, 4 times) can therefore only show a **large** gain, and "no difference" will not mean "equal".

## 4. Proposed changes, by expected effect on a small model

The order is our judgement **[Inference]**. The source supports the principle, not the size of the effect here. For each
change, run Haiku on held-out tasks with the server before and after it, in pairs, and record the measure in the last column.

| # | File | Change | Source | Measure |
|---|---|---|---|---|
| 0 | `evals/models/cases.py` | Add an arm with `ToolSearch` in `--tools`, as users have it. Not a gain, but every result depends on it | [Tool search in Claude Code](https://code.claude.com/docs/en/mcp#configure-tool-search) | Runs that call `analyze`, with and without it |
| 1 | `analyzer.py`, `server.py` | Let `analyze` work with no file: rank all units by risk, fatal rules first, a few lines each. The model no longer has to guess the unit | [Consolidate steps](https://www.anthropic.com/engineering/writing-tools-for-agents) | Units with a trap that were named, then fixed |
| 2 | `analyzer.py` | Put fatal rules first. Say each `why` once, as `risks_left` does. Name the related units to check next at the top | [High-signal answers](https://platform.claude.com/docs/en/agents-and-tools/tool-use/define-tools) | Characters per answer; warnings left unfixed |
| 3 | `server.py` | Rewrite the 7 descriptions: when to use, when not, what comes back, one example. Describe every parameter | [Define tools](https://platform.claude.com/docs/en/agents-and-tools/tool-use/define-tools) | Runs that call each tool; tool errors |
| 4 | `server.py` | Set `anthropic/alwaysLoad` on `analyze`, `test` and `build` | [Per-tool loading](https://code.claude.com/docs/en/mcp#per-tool-alwaysload) | Only visible in the arm of change 0 |
| 5 | `server.py` | Start the instructions with the kind of task and "call `analyze` before the first edit". Say that direct edits are fine, and that `test` and `build` still count | [Server authors](https://code.claude.com/docs/en/mcp#for-mcp-server-authors) | Runs with `analyze` before the first edit, and a `test` after the last |
| 6 | new hook file, `server.py` | Optional hook: after an edit of a `.pas`, return only the risks left in that file. Needs an answer in the hook format | [Hooks](https://code.claude.com/docs/en/hooks#mcp-tool-hook-fields) | Traps left at the end. Its own arm, since it is more than the server |
| 7 | `usage.py` | In a unit report, give counts and only the callers in other units; list all with `routine` | [Limits and filters](https://www.anthropic.com/engineering/writing-tools-for-agents) | Size for `SysTools_TLB.pas`; input tokens |
| 8 | `project.py`, `changes.py` | Errors that help: similar file names, the nearest text and line, what to do after a direct edit | [Helpful errors](https://www.anthropic.com/engineering/writing-tools-for-agents) | Tool errors, and how many are followed by a good call |
| 9 | `changes.py`, `server.py` | Test one `edit` tool in place of `propose` + `apply`, still with the user's approval. Or accept that `apply` is optional | [Fewer tools](https://platform.claude.com/docs/en/agents-and-tools/tool-use/define-tools) | Runs with a full trail of commits. Little effect on success expected |
| 10 | `search.py` | Shorter pieces around the match, 5 by default, and say how many were left out | [Truncation](https://www.anthropic.com/engineering/writing-tools-for-agents) | Input tokens; right document in the first 5 |
| 11 | `server.py`, `ide.py` | Progress during `build` and `test`; `openWorldHint: false` | [Progress](https://modelcontextprotocol.io/specification/2026-07-28/basic/patterns/progress) | Protocol test. No effect on success expected |
| 12 | `server.py` | Speak 2026-07-28 as well as the old handshake; `outputSchema` later, if a program needs it | [Versioning](https://modelcontextprotocol.io/specification/2026-07-28/basic/versioning) | Protocol test. No effect on success expected |

**Do not change everything and measure once,** if the question is which change helped. One combined test on held-out tasks can
show that the new version is better, but not why.

## Limits of this research

- The effects in Anthropic's articles are for its own tools and models. None is about Delphi or about Haiku 5.5.
- We found nothing in Claude Code's MCP page on how `structuredContent` reaches the model.
- The sizes of `analyze` come from local copies of LockBox3, PowerPDF and SysTools, not from the measured runs.
