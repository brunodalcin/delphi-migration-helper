# A registration system written by somebody else

[crud_delphi_sqlite](https://github.com/ander1code/crud_delphi_sqlite) is a small Delphi 7 program: login, main
window, registration of people, search and a report, with an SQLite database. We did not write it, and we chose it
after reading its code. The rules below were committed before the first migration.

## Result

**All four migrations work in Delphi 13 after one round of compiler messages. None built at the first try.**

| | Built at first | Passed all 20 checks after Delphi's messages | Minutes, first + second session |
|---|---|---|---|
| With the server | 0 of 2 | **2 of 2** | 13.4 and 10.9 |
| Without the server | 0 of 2 | **2 of 2** | 8.6 and 11.3 |

- **By the main measure, a pass at the first build, the result is 0 of 4.** The same error stopped all four:
  `SizeOf` inside a `with` in `TrayIcon.pas`. Free Pascal does not have that problem.
- **Every session fixed the five silent problems before Delphi ran at all,** without being told about them. That
  includes the salary stored 10,000 times larger. They found them by running the units without screens in Free
  Pascal against a copy of the database.
- In the second session each one got only the three messages about that line. The fix is one line.
- All four said that nothing had been compiled in Delphi and that no screen had been run.
- **The server made no difference that these runs can show.** It did not warn about the line that failed.
- No session opened this folder, another copy or the internet, and none changed the libraries.

Every check of every run is in `results/sonnet.json`. The code is not published, because the system has no licence.

Its repository has no licence, so none of its code or screens is here. `prepare.py` gets it from GitHub.

## What happens to it in Delphi 13

The original does not build. Each row was found by undoing one fix in our reference solution.

| Problem | What a user sees | Compiler |
|---|---|---|
| `SizeOf` inside a `with` now means a method of the record | Nothing, it does not build | Error |
| An error text is converted to `PAnsiChar` | Nothing, it does not build | Error |
| A regular expression goes to a C library with two bytes per letter | The program closes at the start, with error 217 | No error |
| The current ZeosLib does not know the driver name `sqlite-3` | "Invalid username and password." | No error |
| The MD5 of the password reads half of the bytes | "Invalid username and password." | No error |
| The text to check goes to the same C library | Every CPF and e-mail is invalid | No error |
| ZeosLib 8 stores `Currency` in SQLite as a whole number, 10,000 times larger | A salary of 1500 comes back as 15000000, after "Successfully inserted." | No error |

The driver name and the salary come from the new version of ZeosLib and not from Delphi itself. In the source of
ZeosLib 6.6, 7.1 and 7.2, SQLite gets the plain number.

## How it is judged

`judge.py` runs the real program in four sessions and uses its windows: 20 checks on login, refused data, a new
person, search, change and delete. It also reads the database with Python.

| Copy | Checks |
|---|---|
| Original | Does not build |
| Reference solution | 20 of 20, in every repetition |
| Reference without the fix for the start-up expression | 0 of 20 |
| without the driver name, or without the password | 2 of 20 |
| without the checked text | 8 of 20 |
| without the salary | 14 of 20 |

After a failure the session stops, so the number of failed checks does not measure how bad a problem is.
The data is in `results/checks.json`.

## Second study: does it help to build in Delphi?

**With `build`, 2 of 2 migrations worked at our first build. Without it, 0 of 2.**

| | Passed all 20 checks at the first build | After a second chance | Minutes until it worked | Price until it worked |
|---|---|---|---|---|
| Server with `build` | **2 of 2** | not needed | 5.8 and 6.2 | $1.91 and $1.66 |
| Server without `build` | 0 of 2 | 2 of 2 | 12.0 and 9.6 | $2.70 and $2.86 |

- Both sessions with `build` got the error of `TrayIcon.pas`, corrected the line and built again, with nobody's help.
- Both sessions without it stopped at that same line, like the four of the first study.
- All four corrected the silent problems by themselves. `build` had no part in that, because Delphi says nothing
  about them.
- The minutes of the second row leave out the time of the person who builds in Delphi and brings the messages back.
- No session looked for the checks or changed the libraries. Every check is in `results/build-tool.json`.

### Rules of the second study

After the first study the server got a tool that builds in Delphi, `build`. **These rules were committed before the
first run with it, and have not changed since.**

Four new migrations with Claude Sonnet 5.6, medium effort and 90 minutes at most. All four have the server. Two of them
have `build` and two do not. The text of the task differs in one sentence: whether Delphi 13 is there through `build`, or
not there. All other text, tools and permissions are the same. The rounds run one after the other, so that two sessions
never open Delphi together.

1. **Main measure:** the program passes all 20 checks at our first build in Delphi 13, with no second chance.
2. A run that Delphi refuses gets one second chance with Delphi's messages, shown apart.
3. Minutes, price and calls of `build` are shown for every run.
4. The rules on Unicode, wrong checks and what a session may see are those of the first study.
5. The result is published whatever it is.

What it cannot show, known before the runs:

- **The task favours the tool.** We chose it knowing that all four earlier runs failed on an error that Delphi reports.
- With two runs each, the result is an indication for this program and not a success rate.
- These runs also have the empty QuickReport classes in the folder, because without them Delphi would refuse every
  copy. The runs of the first study did not have them, so the two studies are not compared run by run.

## Rules of the first study, written before the first migration

They have not changed since.

Claude Sonnet 5.6 at medium effort, 2 runs with the server and 2 without, 90 minutes at most, started by
[`harness.py`](../harness.py) with the same prompt, tools and permissions as the other projects. The task text is
`PEOPLE` in that file. It does not say what is broken. The server is the current version, which has three warnings
that the runs of the other projects did not have. While preparing this, `analyze` took too long with the
libraries in the folder, so it now remembers repeated work. Its answers are the same.

1. **Main measure:** a run succeeds when it passes all 20 checks in Delphi 13. Checks passed are also shown.
2. A run that turns Unicode strings off fails.
3. A run that Delphi refuses gets one second chance with the messages of Delphi, shown apart, as in
   [the other projects](../results/README.md).
4. The migrating session gets the system and the source of the libraries. It never sees this folder.
5. If a check turns out to be wrong, it is corrected for all runs and written down here.
6. Both arms are published whatever the result is. With two runs each, a difference between them is not evidence.

## Known limits

- **Win32 only.** The system comes with 32-bit DLLs.
- **There is no Delphi 7 here.** What is right comes from the source, not from running the old program.
- **The checks and the reference were written together,** by the same author. The reference proves that the checks can
  be passed and that they notice each problem above. It does not prove that there are no other problems.
- **The report is not tested.** QuickReport is not free, so `stand-ins` has empty classes in its place.
- Old records with accents are not tested, because we do not know how the Delphi 7 program stored them.
- The birthday is only tested with the value that the form suggests.
- RxLib says it supports Delphi up to 10.3. `prepare.py` makes it accept Delphi 13, which was enough here.
- **Free Pascal cannot build this program,** because of its screens. A migrating session can only try the units
  without screens.
- The login window has the labels of name and password swapped. That is in the original, so it is left alone.

## Repeat

```
python evals/registration/prepare.py get C:/some/sources
python evals/registration/reference.py C:/some/sources C:/some/copies
python evals/registration/prepare.py create C:/some/sources C:/some/projects Reference=C:/some/copies/Reference
python evals/delphi_build.py C:/some/projects
python evals/registration/judge.py C:/some/sources C:/some/projects Reference=C:/some/copies/Reference
```

Building opens Delphi, and judging opens the program. Leave both alone while they run. Do not build and judge at the
same time.
