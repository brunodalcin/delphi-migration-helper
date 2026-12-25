unit PdText;

interface

type
  TWordList = array of string;

function Cut(var S: string; Separator: Char): string;
function PadTo(const S: string; Width: Integer): string;
function NumberTo(Value: Int64; Width: Integer): string;
function AllDigits(const S: string): Boolean;
function WordsOf(const S: string): TWordList;
function ParseCents(const S: string): Currency;

implementation

uses SysUtils, PdTypes;

type
  PCharArray = ^TCharArray;
  TCharArray = array[0..MaxInt div SizeOf(Char) - 1] of Char;

function Cut(var S: string; Separator: Char): string;
var
  P: Integer;
begin
  P := Pos(Separator, S);
  if P = 0 then
    P := Length(S) + 1;
  Result := Trim(Copy(S, 1, P - 1));
  Delete(S, 1, P);
end;

function PadTo(const S: string; Width: Integer): string;
begin
  Result := Copy(S, 1, Width);
  Result := Result + StringOfChar(' ', Width - Length(Result));
end;

function NumberTo(Value: Int64; Width: Integer): string;
begin
  Result := IntToStr(Value);
  while Length(Result) < Width do
    Result := '0' + Result;
end;

function AllDigits(const S: string): Boolean;
var
  I: Integer;
begin
  Result := S <> '';
  for I := 1 to Length(S) do
    if (S[I] < '0') or (S[I] > '9') then
      Result := False;
end;

{ Letters and digits are words, everything else separates them }
function WordsOf(const S: string): TWordList;
var
  Text: PCharArray;
  I, Start, Count: Integer;
  Inside: Boolean;
begin
  Result := nil;
  Count := 0;
  Start := 0;
  Inside := False;
  Text := PCharArray(PChar(S));
  for I := 0 to Length(S) do
    if (Text^[I] >= #192) or (UpCase(Text^[I]) in ['A'..'Z', '0'..'9']) then
    begin
      if not Inside then
        Start := I;
      Inside := True;
    end
    else if Inside then
    begin
      Inside := False;
      Inc(Count);
      SetLength(Result, Count);
      SetString(Result[Count - 1], PChar(@Text^[Start]), I - Start);
    end;
end;

function ParseCents(const S: string): Currency;
var
  Cents: Integer;
begin
  Cents := StrToIntDef(Trim(S), -1);
  if Cents < 0 then
    raise EDepotError.CreateFmt('Wrong amount: %s', [S]);
  Result := Cents;
  Result := Result / 100;
end;

end.
