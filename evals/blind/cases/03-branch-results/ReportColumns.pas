unit ReportColumns;

interface

function LeftColumn(const Text: string; Width: Integer): string;
function RightColumn(const Text: string; Width: Integer): string;
function NumberColumn(Value: Double; Decimals, Width: Integer): string;

implementation

function Blank(Width: Integer): string;
begin
  SetLength(Result, Width);
  if Width > 0 then
    FillChar(Result[1], Width, ' ');
end;

function LeftColumn(const Text: string; Width: Integer): string;
var
  I: Integer;
begin
  Result := Blank(Width);
  for I := 1 to Length(Text) do
    if I <= Width then
      Result[I] := Text[I];
end;

function RightColumn(const Text: string; Width: Integer): string;
begin
  if Length(Text) >= Width then
    Result := Copy(Text, 1, Width)
  else
    Result := Blank(Width - Length(Text)) + Text;
end;

function NumberColumn(Value: Double; Decimals, Width: Integer): string;
var
  Text: string;
begin
  Str(Value:0:Decimals, Text);
  Result := RightColumn(Text, Width);
end;

end.
