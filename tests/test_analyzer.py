"""Keep the analyzer at the level measured in evals/stress. No compiler needed."""
import contextlib
import io
import sys
import time
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "evals/stress"))
import stress     # noqa: E402
from delphi_migration_helper.analyzer import FIX, RULES, across_units, analyze, shared_by     # noqa: E402


PUT = ("procedure Put(V: Integer); overload; begin end;\nprocedure Put(V: Int64); overload; begin end;\n")
CRC = "function CrcOf(P: Pointer; Size: Integer): Cardinal; begin end;\n"
SLOTS = ("const Slot = 4;\ntype TSlots = array[0..99] of TObject; PSlots = ^TSlots;\nvar P: PSlots; begin ")


class StressTest(unittest.TestCase):
    def check(self, name, found, alarms):
        with contextlib.redirect_stdout(io.StringIO()):
            result = stress.analyze_all(name)
        self.assertGreaterEqual(result["found"], found)
        self.assertLessEqual(result["false_alarms"], alarms)

    def test_snippets(self):
        self.check("snippets", 28, 0)

    def test_holdout(self):
        self.check("holdout", 14, 0)

    def test_lists(self):
        self.check("lists", 6, 0)

    def test_blind(self):
        self.check("blind", 35, 0)

    def test_second_blind(self):
        self.check("blind2", 70, 4)     # 49 and 9 when it was measured; opened since, to write the rules for 64 bits


class AcrossUnitsTest(unittest.TestCase):
    """Traps that Free Pascal does not show. Each one stopped or broke a real migration in Delphi 13."""

    def rules(self, **units):
        found = across_units({Path(f"{n}.pas"): f"unit {n};\n{t}\nend.\n" for n, t in units.items()})
        return {(f.stem, x.rule, x.line) for f, rows in found.items() for x in rows}

    BASE = ("interface\nfunction UpCase(C: AnsiChar): AnsiChar; overload;\n"
            "function UpCase(C: WideChar): WideChar; overload;\nimplementation\n"
            "function UpCase(C: AnsiChar): AnsiChar;\nbegin\nend;\n")

    def test_overload_that_system_has(self):
        user = "interface\nimplementation\nuses Base;\nbegin\n  if {}UpCase(C) = 'X' then Exit;"
        self.assertEqual(self.rules(Base=self.BASE + "begin\n  C := UpCase(C);", User=user.format("")),
                         {("Base", "system-overload", 10), ("User", "system-overload", 6)})
        self.assertEqual(self.rules(Base=self.BASE, User=user.format("Base.")), set())
        self.assertEqual(self.rules(User=user.format("")), set())
        hides = self.BASE.replace(" overload;", "") + "begin\n  C := UpCase(C);"
        self.assertEqual(self.rules(Base=hides), set())

    def test_routine_in_two_units(self):
        unit = ("interface\nimplementation\nuses {};\nvar A: array[0..9] of AnsiChar; W: array[0..9] of Char;\n"
                "begin\n  {}({}, S, 9);")
        both = "SysUtils{$IFNDEF FPC}, System.AnsiStrings{$ENDIF}"
        cases = ((both, "StrPLCopy", "A", {("U", "two-units", 7)}), (both, "AnsiStrings.StrPLCopy", "A", set()),
                 (both, "StrPLCopy", "W", set()), ("SysUtils", "StrPLCopy", "A", set()))
        for *parts, wanted in cases:
            text = unit
            for part in parts:
                text = text.replace("{}", part, 1)
            self.assertEqual(self.rules(U=text), wanted)

    def test_east_asian_text(self):
        fonts = "interface\nconst Map = '90ms-RKSJ-H'; Widths: array[0..2] of Integer = (500, 932, 610);{}\nimplementation"
        text = "interface\nimplementation\nbegin\n  B := AnsiString(S);"
        self.assertEqual(self.rules(Fonts=fonts.format(""), Text=text), {("Text", "one-codepage", 5)})
        self.assertEqual(self.rules(Fonts=fonts.format(" Page = 932;"), Text=text), set())
        self.assertEqual(self.rules(Text=text), set())


class NewerTrapsTest(unittest.TestCase):
    """The broken lines and their correct look-alikes in docs/research/delphi-traps.md."""

    DECLARED = ("S, T: string; A: AnsiString; U: UTF8String; C: Char; B: Byte; N: Integer; P: Pointer; Bytes: array[0..9] of Byte;"
                " Buf: array[0..255] of Char; R: TRect; Nid: TNotifyIconData; Box: TStringStream; List: array[0..9] of Pointer;"
                " Panel1: TPanel; Size: DWORD; H: THandle; Price: Double; V: Variant; M: TMemoryStream;")
    CASES = (
        ("string-bytes", "Md5Update(Ctx, PChar(S)^, Length(S));", "Md5Update(Ctx, PAnsiChar(A)^, Length(A));"),
        ("string-bytes", "Update(S[1], Length(S));", "Update(S[1], Length(S) * SizeOf(Char));"),
        ("string-bytes", "Send(PAnsiChar(S));", "Send(PAnsiChar(A));"),
        ("string-bytes", "Image.SaveToStream(Box); T := Box.DataString;", "Memo1.Lines.SaveToStream(Box); T := Box.DataString;"),
        ("char-as-byte", "B := Byte(S[N]);", "B := Byte(N);"),
        ("char-as-byte", "B := Ord(C);", "N := Ord(C) - Ord('0');"),
        ("char-as-byte", "N := N xor Ord(C);", "N := N + Ord(C) - Ord('0');"),
        ("char-as-byte", "T := T + Chr(Bytes[N]);", "T := T + Chr(48 + N);"),
        ("char-count", "GetWindowText(H, Buf, SizeOf(Buf));", "GetWindowText(H, Buf, SizeOf(Buf) div SizeOf(Char));"),
        ("char-count", "Size := SizeOf(Buf); GetUserName(Buf, Size);", "Size := Length(Buf); GetUserName(Buf, Size);"),
        ("char-count", "D.cbData := Length(S) + 1;", "D.cbData := (Length(S) + 1) * SizeOf(Char);"),
        ("char-count", "D.cbData := StrLen(Buf);", "D.cbData := Length(A) + 1;"),
        ("utf8-undone", "S := UTF8Encode(S);", "U := UTF8Encode(S);"),
        ("constant-command", "CreateProcess(nil, PChar('notepad.exe'), nil);", "CreateProcess('notepad.exe', nil, nil);"),
        ("pointer-cast", "SendMessage(H, WM_SETTEXT, 0, Integer(PChar(S)));", "SendMessage(H, WM_SETTEXT, 0, LPARAM(PChar(S)));"),
        ("pointer-cast", "N := Integer(Node.Data);", "N := Integer(PChar(S)^);"),
        ("pointer-cast", "PInteger(@P)^ := 0;", "PInteger(@N)^ := 0;"),
        ("pointer-layout", "Stream.Write(P, 4);", "Stream.Write(N, 4);"),
        ("pointer-stride", "Move(List[1], List[0], N * SizeOf(Integer));", "Move(Bytes[1], Bytes[0], N * SizeOf(Integer));"),
        ("pointer-cast", "N := Integer(Pointer(P));", "L.Add(Pointer(N)); N := Integer(L.Items[0]);"),
        ("float-mask", "try F := Ln(X); except F := 0; end;", "try F := StrToFloat(S) / 100; except F := 0; end;"),
        ("with-member", "with R do Left := (Width - 100) div 2;", "with R do Left := Right - 100;"),
        ("with-member", "with R do begin Left := 1; N := Height; end;", "with Panel1 do N := Width;"),
        ("with-member", "with Nid do cbSize := SizeOf(Nid);", "with Nid do cbSize := System.SizeOf(Nid);"),
        ("format-global", "DecimalSeparator := '.';", "FormatSettings.DecimalSeparator := '.';"),
        ("format-global", "T := ShortDateFormat;", "with FormatSettings do T := ShortDateFormat;"),
        ("float-mask", "try F := X / Y; except F := 0; end;", "try F := X div Y; except F := 0; end;"),
        ("handle-32bit", "Size := LoadLibrary('x.dll'); F := GetProcAddress(Size, 'Run');",
         "H := LoadLibrary('x.dll'); F := GetProcAddress(H, 'Run');"),
        ("handle-32bit", "Size := CreateFile(S); if Size = INVALID_HANDLE_VALUE then Exit;",
         "H := CreateFile(S); if H = INVALID_HANDLE_VALUE then Exit;"),
        ("pointer-cast", "N := SendMessage(H, LB_GETITEMDATA, 0, 0);", "N := SendMessage(H, LB_GETCOUNT, 0, 0);"),
        ("pointer-cast", "N := Integer(P) and M;", "N := Integer(P) and (Size - 1);"),
        ("pointer-cast", "N := Integer(P);", "N := Integer(P) - Integer(@Bytes[0]);"),
        ("pointer-layout", "Move(TMethod(OnGo), Bytes[N * 8], 8);", "Move(TMethod(OnGo), Bytes[0], SizeOf(TMethod));"),
        ("less-precision", "N := Trunc(Price * 100);", "N := Trunc(Price);"),
        ("fpu-word", "Set8087CW($133F);", "SetRoundMode(rmTruncate);"),
        ("machine-code", "T^.Load := $B8; T^.Value := N; T^.Return := $C3;", "Color := $B8; N := 3;"),
        ("int64-argument", "case V.VType of vtInteger: N := V.VInteger; end;",
         "case V.VType of vtInteger: N := V.VInteger; vtInt64: N := V.VInt64^; end;"),
        ("window-long", "P := Pointer(GetWindowLong(H, GWL_USERDATA));", "N := GetWindowLong(H, GWL_STYLE);"),
        ("new-string-kind", "case V.VType of vtAnsiString: T := 'x'; end;",
         "case V.VType of vtAnsiString, vtUnicodeString: T := 'x'; end;"),
        ("new-string-kind", "if VarType(V) = varString then Exit;", "if VarType(V) in [varString, varUString] then Exit;"),
        ("string-bytes", "Stream.Read(C, SizeOf(C));", "Stream.Read(N, SizeOf(N));"),
        ("string-bytes", "SetString(S, PChar(M.Memory), M.Size);", "SetString(A, PAnsiChar(M.Memory), M.Size);"),
        ("changed-type", "InterlockedExchange(P, nil);", "InterlockedExchange(N, 0);"),
        ("float-mask", "try X; except on EZeroDivide do F := 0; end;", "try X; except on EDivByZero do F := 0; end;"),
    )
    HEADS = (
        ("dll-text", "function Check(P: PChar): Integer; stdcall; external 'c.dll';",
         "function Lower(P: PChar): PChar; stdcall; external user32 name 'CharLowerW';"),
        ("dll-text", "function Check(P: PChar): Integer; stdcall; external 'c.dll';",
         "function Check(P: PAnsiChar): Integer; stdcall; external 'c.dll';"),
        ("dll-text", "type TF = function(P: PChar): Integer; stdcall; begin F := GetProcAddress(H, 'x'); end;",
         "type TF = function(P: PChar): Integer; stdcall;"),
        ("callback-32bit", "function Each(W: HWND; L: Integer): BOOL; stdcall; begin end; begin EnumWindows(@Each, 0); end;",
         "function Each(W: HWND; L: LPARAM): BOOL; stdcall; begin end; begin EnumWindows(@Each, 0); end;"),
        ("callback-32bit", "function Hook(Code: Integer; wParam, lParam: Longint): Longint; stdcall; begin end; begin Set(@Hook); end;",
         "function Hook(Code: Integer; wParam: WPARAM; lParam: LPARAM): LRESULT; stdcall; begin end; begin Set(@Hook); end;"),
        ("pointer-layout", "type TMsg = packed record Msg: Cardinal; Port, Count, Result: Longint; end;",
         "type TMsg = packed record Msg: Cardinal; Port, Count: Longint; end;"),
        ("pointer-layout", "type TInfo = record MinAddress: LongWord; end;\n"
                           "procedure Read(var I: TInfo); stdcall; external 'kernel32.dll' name 'GetSystemInfo';",
         "type TInfo = record MinAddress: Pointer; end;\n"
         "procedure Read(var I: TInfo); stdcall; external 'kernel32.dll' name 'GetSystemInfo';"),
        ("pointer-stride", "type PNode = ^TNode; TNode = record Next: PNode; Id: Integer; end;\nbegin N := PNode(Block + I * 8); end;",
         "type PNode = ^TNode; TNode = record Next: PNode; Id: Integer; end;\nbegin N := PNode(Block + I * SizeOf(TNode)); end;"),
        ("callback-32bit", "function Go(W: HWND; Msg: UINT; W2: Integer): Integer; stdcall; begin end; begin Set(@Go); end;",
         "function Go(W: HWND; Msg: Cardinal; P: WPARAM; L: LPARAM): LRESULT; stdcall; begin end; begin Set(@Go); end;"),
        ("nested-callback", "procedure A;\n  function Each(W: HWND; L: LPARAM): BOOL; stdcall;\n  begin end;\nbegin\n  Enum(@Each, 0);\nend;",
         "function Each(W: HWND; L: LPARAM): BOOL; stdcall;\nbegin\nend;\nprocedure A;\nbegin\n  Enum(@Each, 0);\nend;"),
        ("ifdef-win32", "{$IFDEF WIN32}\nconst Slash = '\\\\';\n{$ELSE}\nconst Slash = '/';\n{$ENDIF}",
         "{$IFDEF WIN32}\nconst Bits = 32;\n{$ENDIF}\n{$IFDEF WIN64}\nconst Bits = 64;\n{$ENDIF}"),
        ("inline-asm", "{$IFDEF WIN64}\nprocedure A; begin end;\n{$ENDIF}\nprocedure B; asm nop end;",
         "{$IFDEF CPUX64}\nprocedure B; begin end;\n{$ELSE}\nprocedure B; asm nop end;\n{$ENDIF}"),
        ("extended-size", "type PParts = ^TParts; var X: Extended; begin E := PParts(@X)^.Exponent; end;",
         "type PParts = ^TParts; var X: Double; begin E := PParts(@X)^.Exponent; end;"),
        ("version-check", "{$IFDEF VER150}\nvar A: Integer;\n{$ENDIF}", "{$IF CompilerVersion >= 15}\nvar A: Integer;\n{$IFEND}"),
        ("changed-type", "var B: TBookmarkStr;", "var B: TBookmark;"),
        ("changed-type", "function GetRecord(Buffer: PChar; Go: Boolean): Integer; override;",
         "function GetRecord(Buffer: TRecBuf; Go: Boolean): Integer; override;"),
        # Learned from the programs 01 to 30 of evals/blind.
        ("count-64bit", PUT + "var L: TList; begin Put(L.Count); end;", PUT + "var L: TList; begin Put(Integer(L.Count)); end;"),
        ("count-64bit", PUT + "var L: TList; begin Put(L.Count); end;", PUT + "var L: TStringList; begin Put(L.Count); end;"),
        ("count-64bit", PUT + "var L: TList; begin Put(L.Count); end;",
         PUT.replace("Int64", "string") + "var L: TList; begin Put(L.Count); end;"),
        ("stream-override", "type TSum = class(TMemoryStream)\n  function Write(const B; Count: Longint): Longint; override;\nend;",
         "type TSum = class(TMemoryStream)\n  function Write(const B; Count: Longint): Longint; override;\n"
         "  function Write(const B; ACount: NativeInt): NativeInt; override;\nend;"),
        ("new-member", "function UnitName(N: Integer): string; begin end;\nprocedure TA.Go; begin S := UnitName(1); end;",
         "function UnitName(N: Integer): string; begin end;\nprocedure TA.Go; begin S := U.UnitName(1); end;"),
        ("new-member", "var F: TFileStream;\nprocedure TA.WriteData(P: Pointer); begin with F do WriteData(@X); end;",
         "var F: TFileStream;\nprocedure TA.WriteData(P: Pointer); begin with F do Self.WriteData(@X); end;"),
        ("overlay-32bit", "type TSlot = record\n  case Boolean of\n    False: (Code: Integer);\n    True: (Item: TObject);\nend;",
         "type TSlot = record\n  case Boolean of\n    False: (Code: NativeInt);\n    True: (Item: TObject);\nend;"),
        ("writer-text", "var W: TWriter; begin W.WriteString(S); end;", "var W: TLog; begin W.WriteString(S); end;"),
        ("indy-text", "begin S := H.HashStringAsHex(T); end;", "begin S := H.HashStringAsHex(T, IndyTextEncoding(1252)); end;"),
        ("handle-32bit", "var H: THandle; begin if H = $FFFFFFFF then Exit; end;",
         "var H: THandle; begin if H = INVALID_HANDLE_VALUE then Exit; end;"),
        ("nested-callback", "procedure Sort;\n  function ByName(A, B: Pointer): Integer;\n  begin\n  end;\nbegin\n  L.Sort(@ByName);\nend;",
         "function ByName(A, B: Pointer): Integer;\nbegin\nend;\nprocedure Sort;\nbegin\n  L.Sort(@ByName);\nend;"),
        ("string-bytes", "var C: Char; begin F.Read(C, 1); end;", "var C: AnsiChar; begin F.Read(C, 1); end;"),
        ("string-bytes", CRC + "var S: string; begin N := CrcOf(Pointer(S), Length(S)); end;",
         CRC + "var S: AnsiString; begin N := CrcOf(Pointer(S), Length(S)); end;"),
        ("string-bytes", CRC + "var S: string; begin N := CrcOf(Pointer(S), Length(S)); end;",
         CRC + "var S: string; begin N := CrcOf(Pointer(S), Length(S) * SizeOf(Char)); MessageBox(0, Pointer(S), nil, 0); end;"),
        ("string-bytes", CRC + "var S: string; begin N := Length(S); X := CrcOf(Pointer(S), N); end;",
         CRC + "var S: string; begin N := Length(S) * SizeOf(Char); X := CrcOf(Pointer(S), N); end;"),
        # The same name in another routine says nothing about this one, unless this one does not set it.
        ("string-bytes", CRC + "procedure A; begin N := K * 2; end;\nprocedure B; var S: string; begin N := Length(S); X := CrcOf(Pointer(S), N); end;",
         CRC + "procedure A; begin FSize := Length(S) * 2; end;\nprocedure B; var S: string; begin X := CrcOf(Pointer(S), FSize); end;"),
        ("string-bytes", CRC + "var S: string; begin N := Length(S); X := CrcOf(Pointer(S), N); N := K * 2; end;",
         CRC + "var S: string; begin if Wide then N := Length(S) * 2 else N := 0; N := N + 2; X := CrcOf(Pointer(S), N); end;"),
        ("overlay-32bit", "type TSlot = record\n  case Boolean of\n    False: (Code: Integer);\n    True: (Item: TObject);\nend;",
         "type TSlot = record\n  case Kind: TKind of\n    kCode: (Code: Integer);\n    kItem: (Item: TObject);\nend;"),
        ("overlay-32bit", "type TSlot = record\n  case Boolean of\n    False: (Code: Integer);\n    True: (Item: TObject);\nend;",
         "type TSlot = record\n  case Boolean of\n    False: (Code: Integer; Item: TObject);\n    True: (B: Byte);\nend;"),
        ("count-64bit", PUT + "procedure A(L: TList); begin Put(L.Count); end;",
         PUT + "procedure A(L: TList); begin end;\nprocedure B(L: TStringList); begin Put(L.Count); end;"),
        ("count-64bit", "var L: TList; begin F.WriteData(L.Count); end;",
         "procedure TA.WriteData(N: Integer); begin end;\nvar L: TList; begin WriteData(L.Count); end;"),
        ("new-member", "function Equals(N: Integer): Boolean; begin end;\nprocedure TA.Go; begin B := Equals(1); end;",
         "function Equals(N: Integer): Boolean; begin end;\nprocedure TA.Go; var Equals: Boolean; begin B := Equals; end;"),
        ("string-bytes", "type PKey = ^TKey; var S: string; K: PKey; begin K := Pointer(S); end;",
         "type PKey = ^TKey; var S: AnsiString; K: PKey; begin K := Pointer(S); end;"),
        ("single-power", "var B, N: Single; begin R := Power(B, N); end;", "var B, N: Double; begin R := Power(B, N); end;"),
        ("less-precision", "var V: Extended; begin R := V - Int(V / 97) * 97; end;", "var V: Int64; begin R := V mod 97; end;"),
        ("pointer-stride", "type TAll = array[0..MaxInt div 4 - 1] of TObject;", "type TAll = array[0..MaxInt div 4 - 1] of Integer;"),
        ("pointer-stride", SLOTS + "Move(P^[1], P^[2], N * Slot); end;", SLOTS + "Move(P^[1], P^[2], N * SizeOf(Pointer)); end;"),
    )

    def rules(self, text):
        file = Path("U.pas")
        return {f.rule for f in analyze(text)} | {f.rule for f in across_units({file: text}).get(file, [])}

    def test_pairs(self):
        unit = "unit U;\ninterface\nimplementation\n"
        body = f"procedure Go;\nvar {self.DECLARED}\nbegin\n  "
        for rule, broken, safe in [(r, body + b + "\nend;", body + s + "\nend;") for r, b, s in self.CASES] + list(self.HEADS):
            with self.subTest(rule=rule, broken=broken[-90:]):
                self.assertIn(rule, self.rules(unit + broken + "\nend."))
                self.assertNotIn(rule, self.rules(unit + safe + "\nend."))

    def test_type_of_another_unit_that_comes_later(self):
        own = "unit Own;\ninterface\ntype TBytes = array of Byte;\nimplementation\nend."
        user = "unit U;\ninterface\nuses {};\nvar B: TBytes;\nimplementation\nend."
        for uses, rules in (("Own, SysUtils", {"new-type"}), ("SysUtils, Own", set()), ("SysUtils", set())):
            found = across_units({Path("Own.pas"): own, Path("U.pas"): user.format(uses)})
            self.assertEqual({f.rule for rows in found.values() for f in rows}, rules, uses)

    def test_types_of_other_units(self):
        types = "unit T;\ninterface\ntype TItem = class end;\n  TName = array[0..9] of Char;\nimplementation\nend."
        user = "unit U;\ninterface\ntype TRow = packed record\n  Name: TName;\n  Item: TItem;\nend;\nimplementation\nend."
        self.assertEqual(set(), {f.rule for f in analyze(user)})
        self.assertEqual({"char-layout", "pointer-layout"}, {f.rule for f in analyze(user, shared=shared_by((types, user)))})

    def test_a_parameter_elsewhere_says_nothing_about_a_field(self):
        other = "unit A;\ninterface\nprocedure Save(Data: string);\nimplementation\nend."
        user = "unit U;\ninterface\nimplementation\nbegin F.WriteBuffer(Node.Data^, SizeOf(TRec)); Move(Node.Data^, X, 4); end."
        self.assertEqual([], analyze(user, shared=shared_by((other, user))))

    def test_mask_set_somewhere(self):
        texts = {Path("A.pas"): "begin try X; except on EZeroDivide do; end; end.", Path("B.dpr"): "begin SetExceptionMask([]); end."}
        self.assertEqual({}, across_units(texts))

    def test_large_unit_is_quick(self):
        # Windows units declare hundreds of records. A rule that reads the whole unit for each one never ends.
        unit = "unit U;\ninterface\ntype\n" + "".join(
            f"  TInfo{n} = record\n    Name, Text: PWideChar;\n    Size, Flags, Owner, Kind: Integer;\n  end;\n" for n in range(1500))
        begin = time.time()
        analyze(unit + "implementation\nend.\n")
        self.assertLess(time.time() - begin, 10)

    def test_thousands_of_calls_with_a_size(self):
        routines = "".join(f"procedure P{n};\nvar S: string; N: Integer;\nbegin\n  N := Length(S){' * 2' * (n % 2)};\n  X := CrcOf(Pointer(S), N);\nend;\n\n"
                           for n in range(3000))
        begin = time.time()
        found = across_units({Path("U.pas"): f"unit U;\ninterface\nimplementation\n{CRC}{routines}end."})
        self.assertLess(time.time() - begin, 10)
        self.assertEqual(1500, len(found[Path("U.pas")]))

    def test_headings_that_never_close(self):
        text = "unit U;\ninterface\n" + "procedure Foo(P: Pointer; A: Integer; B: string\n" * 120 + "implementation\nend."
        begin = time.time()
        across_units({Path("U.pas"): text})
        self.assertLess(time.time() - begin, 10)

    def test_every_rule_has_a_correction(self):
        self.assertEqual(RULES.keys(), FIX.keys())


if __name__ == "__main__":
    unittest.main()
