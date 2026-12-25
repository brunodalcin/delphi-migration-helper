unit CgEbcdic;

interface

{ The computer of the customs office works in EBCDIC. In a translated text each character has the
  code of one byte. }
function ToEbcdic(const Text: string): string;
function FromEbcdic(const Text: string): string;

implementation

const
  Unknown = $6F;
  Signs = ' .<(+&!$*);-/,%_>?:#@''="';
  SignCodes: array[1..24] of Byte = ($40, $4B, $4C, $4D, $4E, $50, $5A, $5B, $5C, $5D, $5E, $60,
    $61, $6B, $6C, $6D, $6E, $6F, $7A, $7B, $7C, $7D, $7E, $7F);

var
  Codes: array[0..127] of Byte;
  Letters: array[0..255] of Char;

procedure Range(First: Char; Count, Code: Integer);
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    Codes[Ord(First) + I] := Code + I;
    Letters[Code + I] := Chr(Ord(First) + I);
  end;
end;

procedure MakeTables;
var
  I: Integer;
begin
  for I := 0 to 127 do
    Codes[I] := Unknown;
  for I := 0 to 255 do
    Letters[I] := '?';
  Range('A', 9, $C1);
  Range('J', 9, $D1);
  Range('S', 8, $E2);
  Range('a', 9, $81);
  Range('j', 9, $91);
  Range('s', 8, $A2);
  Range('0', 10, $F0);
  for I := 1 to Length(Signs) do
    Range(Signs[I], 1, SignCodes[I]);
end;

function ToEbcdic(const Text: string): string;
var
  I: Integer;
begin
  SetLength(Result, Length(Text));
  for I := 1 to Length(Text) do
    if Ord(Text[I]) < 128 then
      Result[I] := Chr(Codes[Ord(Text[I])])
    else
      Result[I] := Chr(Unknown);
end;

function FromEbcdic(const Text: string): string;
var
  I: Integer;
begin
  SetLength(Result, Length(Text));
  for I := 1 to Length(Text) do
    Result[I] := Letters[Ord(Text[I]) and $FF];
end;

initialization
  MakeTables;

end.
