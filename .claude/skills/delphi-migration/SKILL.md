---
name: delphi-migration
description: Migrate or audit Delphi 7-2007 code for Delphi 12/13 (Unicode, Win64) with the delphi-migration-helper MCP server, using the original program as the judge. Use when asked to migrate, modernise, update or check a Delphi unit, library or open-source component (TurboPack, TurboPower), including "migrar", "atualizar para Delphi 13" or "essa migração está certa?".
---

# Migrate Delphi code and prove that it behaves the same

The method is adapted from RepoMod-Bench ([arXiv 2602.22518](https://arxiv.org/abs/2602.22518)). Its lesson:
**building is not working**. Agents there built almost everything and passed far fewer behaviour tests, and
results fell sharply as projects grew. So measure build and behaviour apart, and work in small units.

The paper translates programs between languages. Here the language stays, the code is often a library, and
Delphi replaces Docker. The differences are in the steps below.

## 1. Fix the scope

- Pin the exact commit of the original and of the current version. Check the licence.
- List the units in scope and keep the list until the end. Stopping early is a common failure.
- Run `analyze` on every unit. Choose units that read or write bytes: files, mail, formats, pointers, asm.
- "Already updated" libraries count too. An update may compile and still write UTF-16 into a byte format.
- Keep one healthy part as a control. A migration must leave it alone.

## 2. Write the judge before changing code

- For a library, write a small console program (`.dpr`) as the boundary. The same program is used for old and new.
- Pass text as UTF-16 in hex, so the console code page plays no part. Compare files byte by byte.
- Take expected values from an independent source, such as Python or a published standard, not from the new code.
- **The original must pass everything.** If it fails, the check is wrong or the bug is old: fix the check, or
  leave the bug out and write it down. Never "migrate" a bug away without saying so.
- Include accents, `€`, curly quotes, empty input, sizes around block limits, and both Win32 and Win64.
- Run the judge on the current version, to know what is broken before you start.
- Keep these checks out of the project that is being migrated. Put a few simple smoke tests there for `test`.
  If you wrote both the checks and the change, say so: that is weaker evidence than a hidden test.

## 3. Change one unit at a time, with the server

`analyze` → `search` (file formats, conventions, every caller) → `propose` → `apply` → `test` → `undo` if it fails.

- Start with the units others depend on.
- Read each place under `risks_left`, when `test` returns it, and fix it or say why it is safe.
- Not allowed: wrapping the old program, copying in another library, turning Unicode strings off, or
  weakening a check to make it pass.

## 4. Judge in Delphi

Free Pascal is a quick filter. Delphi decides. Call `build` with the main `.dpr`, correct what Delphi refuses, and look
for the same mistake in other places. It also works in the Community Edition. To run the judge you need the `.exe`, and
`build` does not keep it: use `evals/delphi_build.py`, or **Project > Build All Projects** in the IDE. Confirm that each `.exe` is newer than the last change, then judge it.

When a check fails, suspect in this order: the check, the adaptation for Free Pascal, then the library.
Real false alarms from this repository:

- `TStringList` holds one-byte strings in Free Pascal, so correct Delphi code looked broken.
- `Writeln(Find(S, Position), Position)` may read `Position` before the call. Call first, print after.
- `#128` in a comparison is a character of the code page (`€`), not code 128. Use `Ord`.

## 5. Traps that `analyze` may miss

| Look for | Problem |
|---|---|
| `PAnsiChar(Buffer)` where `Buffer` is `PChar` | Bytes are read into a two-byte buffer |
| `Move`, `FillChar`, `GetMem`, `Read`, `Write` with `Length` | Half of the text |
| `SizeOf` of a string constant or a `Char` array | Bytes used as a character count, or the other way round |
| `AnsiUpperCase` changed to `UpperCase` | Accents no longer match when case is ignored |
| `AnsiChar` changed to `Char` in code that writes a file | UTF-16 in the file |
| `ByteType` | For Unicode strings it finds surrogates, not two-byte characters |
| Tables indexed by a character | The index is now a Unicode value |
| 32-bit `asm`, `Integer(Pointer)` | Wrong or truncated on Win64, sometimes passing by luck |
| A new implementation of an old routine | Results may count from 1 instead of 0 |

## 6. Report

Give, for the original, the current and the migrated copy: builds or not, checks passed, Win32 and Win64, and which
compiler. Add what was not tested, old bugs left alone, and who wrote the checks. Do not say the server
helped unless the same work was also done without it.

A complete example, with driver, judge, patch and IDE projects: `evals/turbopack`.
