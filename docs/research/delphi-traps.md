# Delphi traps that `analyze` does not report

The question: which documented changes between Delphi 7 and Delphi 12/13 can break ordinary code without a warning
from `src/delphi_migration_helper/analyzer.py`? Silent and common traps come first.

**Status:** this was read before the current rules existed. Several of these traps are now reported; run `analyze` on a
snippet to know. How many it finds in new code is measured in [evals/improvement](../../evals/improvement/README.md).

## How this was checked

- **RTL** means a file under `C:/Program Files (x86)/Embarcadero/Studio/37.0/source` (Delphi 13), read directly.
- **Search only** means that DocWiki or a forum refused automatic reading, so only extracts from a search engine were
  seen. Open those pages before quoting them.
- The broken lines, or a short form of them, were given to `analyze()`. It reported nothing. The analyzer was
  being edited by somebody else during this work, but its patterns had not changed.
- **Nothing was compiled.** The command-line compiler is disabled in this edition. "Silent" means that we found no
  documented message. "Error" comes from the declared types. Confirm both with `build` before writing a rule.
- The patterns marked **tried** gave the right answer on the broken line and on the look-alike shown. They were not
  run on real projects, so their rate of false alarms is unknown.
- `blank()` removes the contents of strings. A pattern that needs a name in quotes must also read the original text.

## Silent, common

### 1. A DLL written in C gets `PChar`

- Since 2009. `PChar` is now `PWideChar` ([Unicode in RAD Studio][uni], search only). An import has no conversion.
  Seen in `evals/registration/README.md`: the program closed at start.
- Delphi 13: nothing.
- Broken: `function Check(P: PChar): Integer; stdcall; external 'c.dll';`
- Correct: `function Check(P: PAnsiChar): Integer; ...` and call `Check(PAnsiChar(AnsiString(S)))`. Use the code page
  that the DLL expects.
- Detect (tried): a heading with `: PChar`, `: Char` or `: string` in its brackets, followed only by directives and
  `external`. Do the same for a type `= function(...: PChar) ... stdcall|cdecl` whose variable gets `GetProcAddress`.
- Do not flag: `function Lower(P: PChar): PChar; stdcall; external user32 name 'CharLowerW';`. The final `W` is inside
  quotes, so read it from the original text. Our pattern on blanked text gave a false alarm here.

### 2. Bytes of a string go to any routine as an untyped value

- Since 2009. `Length` counts characters and each one takes 2 bytes ([Enabling Applications for Unicode][enable],
  search only). A hash, cipher or `WriteBinaryData` then reads half of the text. RTL does it right:
  `(Length(Value)+1) * SizeOf(Char)` (`rtl/common/System.Win.Registry.pas:579`).
- Delphi 13: nothing. `analyze` checks only `Move`, `FillChar`, `GetMem`, `ReallocMem`, `CompareMem` and stream calls.
- Broken: `Md5Update(Ctx, PChar(S)^, Length(S));` Also `S[1], Length(S)` and `Pointer(S)^, Length(S)`.
- Correct: `B := TEncoding.ANSI.GetBytes(S); Md5Update(Ctx, B[0], Length(B));` and handle an empty `B`.
- Detect (tried): `X[1]`, `PChar(X)^` or `Pointer(X)^`, then a comma and `Length(X)` of the **same** name. Skip a name
  declared as `AnsiString`, `RawByteString`, `TBytes` or an array of bytes.
- Do not flag: `Update(S[1], Length(S) * SizeOf(Char));`. It is right for a new format, though old data still differs.

### 3. A character is cut to a byte

- Since 2009. `Char` has 16 bits, so `Byte(C)` drops the upper half. The existing rule sees `Ord(S[I])` only.
- Delphi 13: nothing found for an explicit cast.
- Broken: `B := Byte(S[I]);`, `B := Ord(C);`. Common in checksums and home-made ciphers.
- Correct: `B := Byte(AnsiString(S)[I]);`, or work on `TEncoding.ANSI.GetBytes(S)`.
- Detect: `(Byte|Ord)(name)` or `(Byte|Ord)(name[...])` where `Types.of(name)` is `char`, `text` or `chars`. For `Ord`,
  also ask that the result goes to a `Byte` or is an index.
- Do not flag: `B := Byte(N);` with `N: Integer`, or `D := Ord(C) - Ord('0');`.

### 4. A buffer size in bytes goes to a Windows call that counts characters

- Since 2009. The plain name is now the `W` function: `GetModuleFileName(... LPWSTR; nSize ...)`
  (RTL `rtl/win/Winapi.Windows.pas:9801`), `GetWindowText(... nMaxCount)` (`:30008`), `GetClassName` (`:30473`).
- Delphi 13: nothing. Windows may write up to twice the size of the buffer.
- Broken: `GetWindowText(H, Buf, SizeOf(Buf));` with `Buf: array[0..255] of Char`
- Correct: `GetWindowText(H, Buf, Length(Buf));`
- Detect (tried): a fixed list of these names and `SizeOf(name)` in the call. Add `GetTempPath`, `GetWindowsDirectory`,
  `GetPrivateProfileString`, and `GetUserName` / `GetComputerName` when the size variable was set with `SizeOf`.
- Do not flag: `GetWindowText(H, Buf, SizeOf(Buf) div SizeOf(Char));` or `GetWindowTextA(H, Buf, SizeOf(Buf));`.

### 5. A text address goes through `Integer(PChar(...))`

- Since XE2, Win64 only. `WPARAM`, `LPARAM` and `LRESULT` have the size of a pointer (RTL
  `rtl/win/Winapi.Windows.pas:3821-3825`). [The Win64 guide][w64] (search only) says to cast to `LPARAM`.
- Delphi 13: it has two new warnings, W1076 and W1077, for such casts ([list of warnings][warn], search only). We did
  not find whether they are on by default. Delphi 12 has neither.
- Broken: `SendMessage(H, WM_SETTEXT, 0, Integer(PChar(S)));`
- Correct: `SendMessage(H, WM_SETTEXT, 0, LPARAM(PChar(S)));`
- Detect (tried): a 32-bit type name, `(`, then `PChar|PAnsiChar|PWideChar` and `(`, with no `^` after the inner bracket. This is a **gap in the existing
  `pointer-cast`**: `root()` removes the inner cast and then sees text, not a pointer.
- Do not flag: `Integer(PChar(S)^)`, which reads one character, or `Integer(StrToInt(S))`.

### 6. `with` on a record that now has members

- `TRect` has `Width`, `Height`, `Size`, `Location`, `Offset`, `Contains` (RTL `rtl/sys/System.Types.pas:212-298`),
  `TSize` has `Width` and `Height` (`:99-122`). Members of the record win over those of the form.
  Version: XE2 is often named, but we did not find an official page that says it.
- Delphi 13: nothing when the types fit. An old call of a routine named `SizeOf`, see 13, is an error.
- Broken, inside a form: `with R do Left := (Width - 100) div 2;` used the width of the form.
- Correct: `R.Left := (Self.Width - 100) div 2;`
- Detect: `with X do` where `X` is declared as `TRect`, `TPoint`, `TSize` or `TSmallPoint`, and the body has one of the
  new names without a dot before it. The body ends at `;`, or at the matching `end`.
- Do not flag: `with R do Left := Right - 100;`, which uses old fields, or `with Panel1 do Width := 10;`.

### 7. `SaveToFile` and text files lose letters

- Since 2009. A `TStrings` without an encoding saves in the ANSI page: `FDefaultEncoding := TEncoding.Default` (RTL
  `rtl/common/System.Classes.pas:6745`, `:7376-7396`), which is `ANSI` on Windows
  (`rtl/sys/System.SysUtils.pas:35227-35231`). `WriteLn` to a text file uses `DefaultSystemCodePage`
  (`rtl/sys/System.pas:12007`, `:15098-15119`). DocWiki says the same for `TStrings` ([TEncoding][enc], search only).
- Delphi 13: nothing. Text of the machine's own code page is still safe, so old files keep working.
- Broken: `Names.SaveToFile('names.txt');` when a user can now type any letter.
- Correct: `Names.SaveToFile('names.txt', TEncoding.UTF8);`. This adds a BOM, so check every reader first.
- Detect: `.SaveToFile(` or `.SaveToStream(` with **one** argument, on a name declared as `TStrings` or `TStringList`, or
  ending in `.Lines` or `.Items`. This is true of nearly all programs. Report it once per unit, as information.
- Do not flag: `Bitmap.SaveToFile('a.bmp');` or a call with an encoding.

### 8. Division by zero no longer raises

- Since 12.0. Floating-point exceptions are masked on every platform ([exception masks][fp], search only). In RTL,
  `Default8087CW = $033F` and `DefaultMXCSR = $1F80` (`rtl/sys/System.pas:2139`, `:2144`).
- Delphi 13: nothing. The result is `INF` or `NAN`, which can reach a screen or a database.
- Broken: `try F := A / B; except on EZeroDivide do F := 0; end;`
- Correct: `if B = 0 then F := 0 else F := A / B;`, or `SetExceptionMask([exPrecision, exUnderflow, exDenormalized])` from
  `System.Math` at the start of the program.
- Detect (tried): `on` with `EZeroDivide`, `EInvalidOp`, `EOverflow`, `EUnderflow` or `EMathError`. Skip the project if it
  calls `SetExceptionMask` or `Set8087CW`. A plain `except` around `/` is a second, weaker signal.
- Do not flag: `on EDivByZero do`. That one belongs to `div` and is a different class
  (`rtl/sys/System.SysUtils.pas:539`, `:545`).

### 9. `cbData` of `WM_COPYDATA` counts characters

- Since 2009. The record holds `cbData: DWORD`, a count of bytes, beside `lpData: Pointer`
  (RTL `rtl/win/Winapi.Windows.pas:25303-25307`).
- Delphi 13: nothing. The other program gets half of the text. If it is old, it also expects ANSI.
- Broken: `D.cbData := Length(S) + 1; D.lpData := PChar(S);`
- Correct: `A := AnsiString(S); D.cbData := Length(A) + 1; D.lpData := PAnsiChar(A);` for an old receiver.
- Detect (tried): `cbData :=` with `Length(X)` or `StrLen(X)`, no `SizeOf`, and `X` not declared as ANSI.
- Do not flag: `D.cbData := (Length(S) + 1) * SizeOf(Char);` or `D.cbData := SizeOf(Rec);`.

### 10. UTF-8 text is put back into a `string`

- Since 2009. `UTF8Encode` returns a `RawByteString` (RTL `rtl/sys/System.pas:2723`), and `AnsiToUtf8` too (`:2759`). A
  `string` variable is UTF-16, so the text is converted back and the UTF-8 bytes are gone.
- Delphi 13: at most W1057, an implicit string conversion ([W1057][warn], search only). We did not confirm that the
  conversion was applied on this exact line.
- Broken: `S := UTF8Encode(S); Socket.SendText(S);`
- Correct: `U: UTF8String; U := UTF8Encode(S);` and send the bytes of `U`.
- Detect (tried): `X := UTF8Encode(` or `X := AnsiToUtf8(` where `Types.of(X)` is `text`.
- Do not flag: `U := UTF8Encode(S);` with `U: UTF8String`, `RawByteString` or `AnsiString`.

### 11. A string is used as a box for binary data

- Since 2009. `TStringStream.Create(S)` encodes with `TEncoding.Default`, and `DataString` decodes (RTL
  `rtl/common/System.Classes.pas:10279-10290`, `:10334-10340`). `TBlobField.AsString` decodes as ANSI
  (`data/Data.DB.pas:9049-9057`).
- Delphi 13: nothing. Bytes with no letter in the code page may change.
- Broken: `SS := TStringStream.Create(''); Image.SaveToStream(SS); S := SS.DataString;`
- Correct: `TBytesStream` or `TMemoryStream`; for a field, `AsBytes` (`data/Data.DB.pas:773`).
- Detect: a `TStringStream` variable passed to `SaveToStream`, `LoadFromStream` or `CopyFrom` in the same routine where
  `DataString` is read.
- Do not flag: `Memo1.Lines.SaveToStream(SS);`, or a `TStringStream` that only holds text.

### 12. `CreateProcess` gets a constant command line

- Since 2009. The plain name is `CreateProcessW` (RTL `rtl/win/Winapi.Windows.pas:9813`, `:39583`), which may write into
  the text. It must not be read-only memory ([Microsoft][cp] and [DocWiki][enable], search only).
- Delphi 13: nothing. The call may stop with an access violation.
- Broken: `CreateProcess(nil, PChar('notepad.exe'), nil, nil, False, 0, nil, nil, SI, PI);`
- Correct: `Cmd := 'notepad.exe'; UniqueString(Cmd); CreateProcess(nil, PChar(Cmd), ...);`
- Detect (tried): a quote as the start of the second argument, with or without `PChar(`. Also a name declared as `const`.
- Do not flag: `CreateProcess('notepad.exe', nil, ...)`, where only the first argument is constant, or `CreateProcessA`.

## Not silent, but common: each one costs a build

| # | Trap | Since | Delphi 13 | Broken | Correct | Detect, and what not to flag |
|---|---|---|---|---|---|---|
| 13 | `SizeOf` in a `with` now means a method of the record. `TNotifyIconData`, `TNonClientMetrics`, `TMCHitTestInfo` have one (RTL `Winapi.ShellAPI.pas:695`, `Winapi.Windows.pas:32986`, `Winapi.CommCtrl.pas:8763`) | Not found | Error, seen in `evals/registration` | `with Nid do cbSize := SizeOf(Nid);` | `System.SizeOf(Nid)` | `with X do` where `X` has one of these types, then `SizeOf(` with no dot before. Not `with Nid do cbSize := System.SizeOf(Nid)` |
| 14 | Global format variables are gone. Only the record `FormatSettings` is left (RTL `System.SysUtils.pas:986-1002`, `:1041`) | Not found | Error | `DecimalSeparator := '.';` | `FormatSettings.DecimalSeparator := '.';` | The list of names with no dot before and no declaration in the unit (tried). Not `FS.DecimalSeparator` or a use inside `with FS do` |
| 15 | `TBookmark` is `TArray<Byte>`, and `DataSet.Bookmark` has that type. `TBookmarkStr` is still an `AnsiString` (RTL `Data.DB.pas:2525-2527`, `:2996`) | 2009 for bytes, not confirmed | Error | `var B: TBookmarkStr; B := T.Bookmark;` | `var B: TBookmark;` | The word `TBookmarkStr`. Not `TBookmark` with `GetBookmark` |
| 16 | Methods of a `TDataSet` descendant take `TRecBuf` or `TRecordBuffer`, not `PChar` (RTL `Data.DB.pas:2534-2538`, `:2897-2899`). `DataEvent` takes `NativeInt` (`:2733`) | Several | Error on `override` | `function GetRecord(Buffer: PChar; ...); override;` | `Buffer: TRecBuf` | `Buffer: PChar` or `Info: Longint` in a heading with `override`. Not a class that is not a data set |
| 17 | Overloads for both `Integer` and `NativeInt`, or `Int64` and `NativeInt`: `NativeInt` is no longer its own type ([Embarcadero blog][ni], read) | 12 | Error, a redeclaration | `procedure P(A: Integer); overload; procedure P(A: NativeInt); overload;` | Keep one of them | Only for code already ported to XE2 or later. Delphi 7 code cannot have it |

## Silent, less common

### 18. A Windows callback takes a 32-bit parameter

- Since XE2, Win64 only. `TFNWndEnumProc` and `TFNTimerProc` are plain pointers (RTL
  `rtl/win/Winapi.Windows.pas:3889`, `:23866-23870`), so the compiler cannot compare the parameters.
- Broken: `function Each(W: HWND; L: Integer): BOOL; stdcall;` when `L` carries an object or an address.
- Correct: `function Each(W: HWND; L: LPARAM): BOOL; stdcall;`
- Detect (tried): a `stdcall` function whose first parameter is `HWND` and that has an `Integer`, `Longint` or `DWORD`
  parameter, **and** `@Each` occurs in the unit. The last condition removes most false alarms.
- Do not flag: a declaration with `external`, or `L: Integer` that only carries a number.
- A nested routine as callback is also not allowed by the language ([Procedural Types][proc], search only), and
  `@Nested` hides it from the compiler for the same reason. We found no page on how it fails in Win64.

### 19. ZeosLib 8.0 stores `Currency` 10,000 times larger in SQLite

- From ZeosLib, not Delphi. A user reports that 1.23 set with `AsCurrency` is stored as 12300 after 7.2. A maintainer
  answers that he thinks it is solved in the branch `8.0-patches` ([forum][zeos], search only: the forum asks for a
  CAPTCHA, which we did not pass). `evals/registration/README.md` measured the same factor.
- Broken: `Q.ParamByName('salary').AsCurrency := V;`. Correct: `AsFloat`, or a corrected ZeosLib.
- Detect: `.AsCurrency :=` in a project that uses `ZConnection` or `ZDataset` **and** contains `sqlite`, read from the
  original text and the `.dfm` files. Do not flag reads, or a project with another database.

## Two corrections to existing rules

- **`window-long` is out of date for Delphi 13.** `GetWindowLong` returns `NativeInt` and calls `GetWindowLongPtr` (RTL
  `rtl/win/Winapi.Windows.pas:30418`, `:42412-42415`). What still breaks is a result kept in 32 bits:
  `I: Integer; I := GetWindowLong(...)`. We did not find in which version this changed. Also, `GetWindowLongA` now calls
  the plain name, which is the `W` function on Win64 (`:42416-42418`, `:43661`).
- **`pointer-cast` misses `Integer(PChar(S))`.** See trap 5.

## Looked at and left out

| Idea | Why it is left out |
|---|---|
| `GetProcAddress` with `PAnsiChar` or `PChar` | Both have an overload (RTL `Winapi.Windows.pas:5919-5921`) |
| `C in ['a'..'z']` and `CharInSet` | W1050 is given, and the code is right for these sets ([Unicode][uni], search only) |
| `TThread.Resume`, `Suspend`, old `FileAge` | Still there and marked deprecated, so Delphi says it (RTL `System.Classes.pas:1915-1919`, `System.SysUtils.pas:1541`) |
| `PAnsiChar(S)` with a `string` | W1044 is given ([W1044][warn], search only). Still worth a rule, since a pass in Free Pascal does not show it |
| `TList.Count` and `IndexOf` are `NativeInt` since 12 | True (RTL `System.Classes.pas:264-310`), but an `Integer` only fails above 2 billion items. `TStringList.Count` is still `Integer` (`:867`) |
| `TIniFile` | It calls the `W` functions with a correct count of characters (`System.IniFiles.pas:1258-1266`) |
| Clipboard text | `SetAsText` counts bytes itself (`Vcl.Clipbrd.pas:376-379`) |
| `Extended`, 32-bit `asm`, BDE | Already covered by rules |
| `THandle` cast to `Integer`, other `TWinControl` changes | We found no source that shows a real failure |

[uni]: https://docwiki.embarcadero.com/RADStudio/Alexandria/en/Unicode_in_RAD_Studio
[enable]: https://docwiki.embarcadero.com/RADStudio/Sydney/en/Enabling_Applications_for_Unicode
[w64]: https://docwiki.embarcadero.com/RADStudio/Sydney/en/Converting_32-bit_Delphi_Applications_to_64-bit_Windows
[warn]: https://docwiki.embarcadero.com/RADStudio/Florence/en/Warning_messages_(Delphi)
[enc]: https://docwiki.embarcadero.com/RADStudio/Alexandria/en/Using_TEncoding_for_Unicode_Files
[fp]: https://docwiki.embarcadero.com/RADStudio/Athens/en/Floating_Point_Operation_Exception_Masks
[cp]: https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-createprocessw
[ni]: https://blogs.embarcadero.com/yukon-beta-blog-nativeint-as-a-weak-alias/
[proc]: https://docwiki.embarcadero.com/RADStudio/Sydney/en/Procedural_Types_(Delphi)
[zeos]: https://zeoslib.sourceforge.io/viewtopic.php?p=293280
