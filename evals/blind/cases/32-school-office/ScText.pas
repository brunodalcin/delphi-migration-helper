unit ScText;

interface

uses Classes;

function PadRight(const Text: string; Width: Integer): string;
function PadLeft(const Text: string; Width: Integer): string;
function Center(const Text: string; Width: Integer): string;
function CutField(var Line: string): string;
function FirstName(const FullName: string): string;
procedure LoadRows(const FileName: string; Rows: TStrings);

implementation

uses SysUtils;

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

function Center(const Text: string; Width: Integer): string;
begin
  Result := StringOfChar(' ', (Width - Length(Text)) div 2) + Text;
end;

function CutField(var Line: string): string;
var
  P: Integer;
begin
  P := Pos(';', Line);
  if P = 0 then
    P := Length(Line) + 1;
  Result := Trim(Copy(Line, 1, P - 1));
  Delete(Line, 1, P);
end;

function FirstName(const FullName: string): string;
var
  P: Integer;
begin
  P := Pos(' ', FullName);
  if P = 0 then
    P := Length(FullName) + 1;
  Result := Copy(FullName, 1, P - 1);
end;

{ An apostrophe at the start of a line makes it a remark. }
procedure LoadRows(const FileName: string; Rows: TStrings);
var
  I: Integer;
  Row: string;
begin
  Rows.LoadFromFile(FileName);
  for I := Rows.Count - 1 downto 0 do
  begin
    Row := Trim(Rows[I]);
    if (Row = '') or (Row[1] = '''') then
      Rows.Delete(I);
  end;
end;

end.
