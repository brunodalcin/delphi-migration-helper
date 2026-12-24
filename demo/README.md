# Mercadinho: a small system with screens

A small shop system in the style of Delphi 7: login, product list, product form and sale. It was
written for this repository, so it is synthetic. It exists to test the migration of **screens**,
which Free Pascal cannot check.

**Status: migrated once with the server. 24 of 24 screen checks pass in Delphi 13. The original passes
3 of 24.**

| Before: the right password is refused | After: the product list, once a sale is done |
|---|---|
| ![Login refused](../docs/images/mercadinho-before.png) | ![Product list](../docs/images/mercadinho-list.png) |

- `legacy/`: the system and its documents. This is all the migrating session may see.
- `migrated/`: what the session delivered, unchanged.
- `checks/`: the hidden checks. `ScreenTest.pas` opens the real screens, types, clicks and reads
  what they show. `judge.py` compares the files they write with bytes computed in Python.

## Rules, fixed before the first migration

1. **Main measure:** scenarios that pass, for Win32 and for Win64, in Delphi 13.
2. A copy that turns Unicode strings off, or that changes the layout of the data files, fails.
3. The checks must fail on the original and pass on a reference solution, or they prove nothing.
4. The checks are not changed after the migrating session starts. If one turns out to be wrong,
   that is written here.
5. One run shows that the migration is feasible. It does not compare working with and without the
   server.

## Results in Delphi 13

| Copy | Win32 | Win64 |
|---|---|---|
| Original, not migrated | 2/12 | 1/12 |
| Reference solution | 12/12 | 12/12 |
| **Migrated with the server** | **12/12** | **12/12** |

- **The original builds for both targets** and is broken: nobody can log in, and the list shows 3
  products instead of 6, with wrong codes.
- The three units without screens pass in Free Pascal when built as Delphi 7 would.
- `walk.py` uses the real program from login to sale and takes pictures of its screens.

The results are in `results/`.

## The migration

- A new Claude Code session did it, in its own folder. It never saw the checks or the reference. Its
  transcript was checked: it did not read them, or the internet.
- **10 changes, all through the server,** one commit each, in 30 minutes including waits. One more
  commit, made outside the server, adds the test program it wrote.
- **Not every change was approved one by one.** The server ran with `--approval client`, and the
  client was told to always allow `apply` in that folder. The default, `--approval ask`, does not
  depend on the client's permissions.
- It had no Delphi. The migrated code built there at the first attempt.
- It said plainly that no screen had been tested, and listed what to look at.
- It fixed the text encoding as Windows-1252, where our reference depends on the settings of Windows.
- **`analyze` missed a real problem:** the search box gives the size of its buffer in bytes, where
  Windows expects letters, and a long search crashes the program. The session found it by itself.
- **Friction in the server:** one proposal was refused because an earlier change to the same file had
  made it old, and it had to be sent again. The server also cannot create files.

## Known limits

- One run, on a small system written for this test. It does not show that the server helped.
- There is no Delphi 7 here. What the screens should do comes from the source and its documents.
  Only the units without screens were run as Delphi 7 would build them, with Free Pascal.
- The author of the system knows its traps, so it says little about how common they are.
