unit HtText;

interface

uses Classes;

function PadRight(const Text: string; Width: Integer): string;
function PadLeft(const Text: string; Width: Integer): string;
function PadZero(Value, Width: Integer): string;
function NextField(var Line: string; Separator: Char): string;
function OnlyDigits(const Text: string): Boolean;
procedure LoadTable(const FileName: string; Lines: TStrings);

implementation

uses SysUtils, HtTypes;

function PadRight(const Text: string; Width: Integer): string;
begin
  Result := Copy(Text, 1, Width);
  Result := Result + StringOfChar(' ', Width - Length(Result));
end;

function PadLeft(const Text: string; Width: Integer): string;
begin
  Result := Copy(Text, 1, Width);
  Result := StringOfChar(' ', Width - Length(Result)) + Result;
end;

function PadZero(Value, Width: Integer): string;
begin
  Result := IntToStr(Value);
  if Length(Result) > Width then
    raise EHotelError.CreateFmt('%d does not fit in %d digits', [Value, Width]);
  Result := StringOfChar('0', Width - Length(Result)) + Result;
end;

function NextField(var Line: string; Separator: Char): string;
var
  P: Integer;
begin
  P := Pos(Separator, Line);
  if P = 0 then
    P := Length(Line) + 1;
  Result := Trim(Copy(Line, 1, P - 1));
  Delete(Line, 1, P);
end;

function OnlyDigits(const Text: string): Boolean;
var
  I: Integer;
begin
  Result := Text <> '';
  for I := 1 to Length(Text) do
    if (Text[I] < '0') or (Text[I] > '9') then
      Result := False;
end;

{ Tables are kept by hand in Notepad: blank lines and lines with # are skipped. }
procedure LoadTable(const FileName: string; Lines: TStrings);
var
  I: Integer;
begin
  Lines.LoadFromFile(FileName);
  for I := Lines.Count - 1 downto 0 do
    if (Trim(Lines[I]) = '') or (Copy(Trim(Lines[I]), 1, 1) = '#') then
      Lines.Delete(I);
end;

end.
