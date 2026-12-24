# TurboPack: three libraries that are already "updated"

[SysTools](https://github.com/TurboPack/SysTools), [PowerPDF](https://github.com/TurboPack/PowerPDF) and
[LockBox3](https://github.com/TurboPack/LockBox3) are old Delphi libraries that TurboPack keeps building in new versions. The question here is not
whether they compile, but whether they still do what they did in Delphi 7.

**Status: checked with Free Pascal and with Delphi 13 Community Edition.** Checks passed in Delphi 13:

| Copy | Win32 | Win64 |
|---|---|---|
| SysTools, current | **6/22** | **4/22** |
| SysTools with [systools.patch](systools.patch) | 22/22 | 22/22 |
| PowerPDF, current | **5/14** | **5/14** |
| PowerPDF with [powerpdf.patch](powerpdf.patch) | 14/14 | 14/14 |
| LockBox3, current | 20/20 | 20/20 |

And in Free Pascal, which can also build the old versions:

| Copy | Commit | Win32 | Win64 |
|---|---|---|---|
| SysTools, first commit, built as Delphi 7 would | `0751544` | 22/22 | not applicable |
| SysTools, current | `77cf9b9` | **6/22** | **5/22** |
| SysTools with the patch | same | 22/22 | 22/22 |
| PowerPDF, first commit (2014), built as Delphi 7 would | `442e394` | 14/14 | not applicable |
| PowerPDF, current, last saved with Delphi 12.3 | `a7b4b0f03c` | **5/14** | **5/14** |
| PowerPDF with [powerpdf.patch](powerpdf.patch) | same | 14/14 | 14/14 |
| LockBox3, current | `7b99de202d` | 16/16 | 16/16 |

This is not a comparison with and without the MCP server. For each library, one Claude session chose the
checks, wrote the patch and read the results, so a full score is weaker evidence than a hidden test.

## SysTools: e-mail attachments and text search do not work

The method follows RepoMod-Bench ([arXiv 2602.22518](https://arxiv.org/abs/2602.22518)): the original program
is the reference, the same black-box checks run on every copy, and building is counted apart from working.
[StTool.dpr](StTool.dpr) gives the library a command line, and [systools.py](systools.py) compares its output with
values made in Python. The original had to pass all 22 checks before they were used on the other copies.

The current version builds without errors and fails like this:

| Unit | What fails | Why |
|---|---|---|
| `StMime` | Base64, uuencode, quoted-printable and whole messages are written in UTF-16, part of them cut. Attachments are not found | `AnsiChar` became `Char`, also in the buffers that go to the file |
| `StRegEx` | Searching a file finds nothing, and replacing writes garbage | One-byte text is read into a two-byte buffer |
| `StBase`, `StStrL` | `1FH` is not a number any more. Quoted words come out half empty | `Move` copies as many bytes as there are characters |
| `StOStr` | The position found is off by one | The new search counts from 1, the old one from 0 |
| `StUtils`, `StBase` | On Win64, arrays and matrices cannot be created, and moving a pointer crashes | 32-bit assembly, and a pointer kept in 32 bits |

`StMerge`, the control, passes in every copy and was not changed.

The patch changes 6 units. It was made on a copy adapted to Free Pascal, with `propose`, `apply` and `test` of our
server, in 9 changes, and then carried over to the original files. The proposals were approved by a script, not by a person.

Two things only Delphi showed. On Win64, arrays and matrices cannot be created, while in Free Pascal the
same check passes by luck. And our own test program was wrong: it printed a position in the same
`Writeln` as the call that sets it, and Delphi for Win32 read the old value. That was corrected and everything ran again.

One more check, reading old uuencoded mail, is not in the score because the first commit crashes on it. It fails in the
current version and passes with the patch.

Old bugs we saw and left alone: the uuencode decoder damages a last line whose size is not a multiple of 3;
a quoted-printable line that ends in a space loses its line break; `StMerge` does not initialise `Discard`; and
old attachments that start after the first 32 KB may be missed.

## PowerPDF: it builds, and the text is in the wrong place

All of these work in the old build and fail in the current one, with no error message:

| What fails | Why |
|---|---|
| Width of `€`, curly quotes, dashes, `…`, `•` and `™`. Line breaks and right alignment follow it: a sample line ends 56 points past the margin | The width table is indexed by the old one-byte code (32 to 255), and is now searched with the Unicode value. `€` went from 128 to 8364 |
| An image whose name has `€` | `#` and two digits hold one byte; the name is written as `#20AC` |
| All Japanese and Chinese text, written as `?` | `ByteType` used to find two-byte characters. For Unicode strings it only finds surrogates |

**The first one was noticed and half fixed.** The width table was an array of 256 entries, so the
Unicode value read past its end. A 2016 commit replaced it with a dictionary, because the array
["was too small"](https://github.com/TurboPack/PowerPDF/commit/ac64391). The bad read stopped, and
the wrong width stayed.

The patch changes 6 units. Each font now says which code page its text uses, and widths are looked up
with the same bytes that go to the file. Titles outside ASCII are written in UTF-16, so Polish or
Japanese titles now work on any Windows, which the old version could not do.

**The checks caught a mistake in the patch itself.** `Value[i] < #128` looks like a test for ASCII, but
the compiler reads `#128` as byte 128 of the code page, which is `€`. The patch uses `Ord` instead.

## LockBox3: nothing to migrate in what was tested

Eight hashes agree with Python for 11 file sizes, and eight ciphers agree with published or OpenSSL
values. It is kept as a control: healthy code that a migration should leave alone. No patch was written.

`TCodec`, which most programs use, reads attributes at run time and does not build with Free Pascal.
It is covered only by the Delphi run, which has 4 more checks. RSA, signatures and the OpenSSL wrapper are not tested.

## What our analyzer says about them

- **SysTools:** `analyze` was used to choose the units. It does not report the `PAnsiChar` cast over a `Char` buffer
  in `StRegEx`, the change from `AnsiUpperCase` to `UpperCase`, nor the position that is off by one.
- **PowerPDF: 8 findings.** They include the width line and the image name line. The `ByteType` trap
  is not reported, and the analyzer has no rule for it, nor for literals such as `#128`.
- **LockBox3: 74 findings,** most of them in one unit, while every check passes. They were not reviewed one by one,
  so this is not a count of false alarms, but it is a lot to read for code that works.

## Reproduce

```
python evals/turbopack/sources.py .cache/turbopack
python evals/turbopack/pdf.py .cache/turbopack/PowerPDF-legacy --old
python evals/turbopack/pdf.py .cache/turbopack/PowerPDF-current/Source
python evals/turbopack/pdf.py .cache/turbopack/PowerPDF-migrated/Source
python evals/turbopack/lockbox.py .cache/turbopack/LockBox3-current
python evals/turbopack/systools.py .cache/turbopack/SysTools-legacy/source --old
python evals/turbopack/systools.py .cache/turbopack/SysTools-current/source
python evals/turbopack/systools.py .cache/turbopack/SysTools-migrated/source
```

For Delphi 13, whose Community Edition only builds inside the IDE:

```
python evals/turbopack/ide.py create .cache/turbopack .cache/turbopack/delphi
```

Open `.cache/turbopack/delphi/All.groupproj`, use **Project > Build All Projects**, and then:

```
python evals/turbopack/ide.py check .cache/turbopack/delphi --json evals/turbopack/results/delphi13.json
```

## Limits

- Free Pascal gets a copy with small mechanical changes (`adapt` in each script): no unit scope names,
  no attributes, and `Longint` in one `Realloc`. The algorithms are the same.
- SysTools has 84 units in `source`. Only the ones named above and what they use were tested, and `StBarC`, dates,
  dialogs and most other parts were not.
- The visual parts of PowerPDF were not tested: report designer, bitmap and JPEG images, printing.
- With `USE_JPFONTS`, two places still hold Japanese text as byte literals: line breaks in `PdfDoc` and
  font names in `PReport`. The patch does not touch them. That option is off by default.
- Characters outside the code page of the font are still written as `?`, as before.
- The old Japanese and Chinese runs set the two-byte ranges by hand, since this Windows is Western.

The libraries are not copied here. PowerPDF is under the GNU Library General Public License, version 2 or
later, and so is `powerpdf.patch`, unlike the rest of this repository. SysTools is under MPL 1.1,
and so is `systools.patch`. LockBox3 is under MPL 1.1 or LGPL.
