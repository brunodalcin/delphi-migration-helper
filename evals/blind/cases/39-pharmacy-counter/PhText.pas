unit PhText;

interface

uses Classes;

function NextField(var Line: string; Separator: Char): string;
function PadRight(const S: string; Width: Integer): string;
function PadLeft(const S: string; Width: Integer): string;
function ZeroFill(Value: Int64; Width: Integer): string;
function OnlyDigits(const S: string): string;
procedure WrapText32(const S: string; Width: Integer; Lines: TStrings);
function ContainsText(const Part, Text: string): Boolean;
function StartsWord(const Part, Text: string): Boolean;

implementation

uses SysUtils;

function NextField(var Line: string; Separator: Char): string;
var
  P: Integer;
begin
  P := Pos(Separator, Line);
  if P = 0 then
  begin
    Result := Trim(Line);
    Line := '';
  end
  else
  begin
    Result := Trim(Copy(Line, 1, P - 1));
    Delete(Line, 1, P);
  end;
end;

function PadRight(const S: string; Width: Integer): string;
begin
  Result := Copy(S, 1, Width);
  Result := Result + StringOfChar(' ', Width - Length(Result));
end;

function PadLeft(const S: string; Width: Integer): string;
begin
  Result := S;
  if Length(Result) < Width then
    Result := StringOfChar(' ', Width - Length(Result)) + Result;
end;

function ZeroFill(Value: Int64; Width: Integer): string;
begin
  Result := IntToStr(Value);
  while Length(Result) < Width do
    Result := '0' + Result;
end;

function OnlyDigits(const S: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(S) do
    if (S[I] >= '0') and (S[I] <= '9') then
      Result := Result + S[I];
end;

procedure WrapText32(const S: string; Width: Integer; Lines: TStrings);
var
  Rest, Line: string;
  P: Integer;
begin
  Rest := Trim(S);
  while Length(Rest) > Width do
  begin
    P := Width + 1;
    while (P > 0) and (Rest[P] <> ' ') do
      Dec(P);
    if P = 0 then
      P := Width + 1;
    Line := TrimRight(Copy(Rest, 1, P - 1));
    Lines.Add(Line);
    Rest := TrimLeft(Copy(Rest, P, MaxInt));
  end;
  if Rest <> '' then
    Lines.Add(Rest);
end;

{ Text may be the name of a drug, Part is what the attendant types }
function ContainsText(const Part, Text: string): Boolean;
begin
  Result := (Part = '') or (Pos(AnsiUpperCase(Part), AnsiUpperCase(Text)) > 0);
end;

function StartsWord(const Part, Text: string): Boolean;
var
  Upper: string;
begin
  Upper := ' ' + AnsiUpperCase(Text);
  Result := Pos(' ' + AnsiUpperCase(Part), Upper) > 0;
end;

end.
