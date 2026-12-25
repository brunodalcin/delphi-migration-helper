unit CallText;

interface

{ Columns of the reports. Numbers go to the right, amounts with two decimals. }
function Cell(const Text: string; Width: Integer): string; overload;
function Cell(Value: Integer; Width: Integer): string; overload;
function Cell(Value: Int64; Width: Integer): string; overload;
function Cell(Value: Currency; Width: Integer): string; overload;
function CellRight(const Text: string; Width: Integer): string;
function AmountText(Value: Currency): string;
function RuleLine(Width: Integer): string;

implementation

uses SysUtils;

function AmountText(Value: Currency): string;
var
  Cents: Int64;
begin
  Cents := Round(Value * 100);
  Result := IntToStr(Abs(Cents) div 100) + '.' + Format('%.2d', [Abs(Cents) mod 100]);
  if Cents < 0 then
    Result := '-' + Result;
end;

function CellRight(const Text: string; Width: Integer): string;
begin
  Result := StringOfChar(' ', Width - Length(Text)) + Text;
end;

function Cell(const Text: string; Width: Integer): string;
begin
  Result := Copy(Text, 1, Width);
  Result := Result + StringOfChar(' ', Width - Length(Result));
end;

function Cell(Value: Integer; Width: Integer): string;
begin
  Result := CellRight(IntToStr(Value), Width);
end;

function Cell(Value: Int64; Width: Integer): string;
begin
  Result := CellRight(IntToStr(Value), Width);
end;

function Cell(Value: Currency; Width: Integer): string;
begin
  Result := CellRight(AmountText(Value), Width);
end;

function RuleLine(Width: Integer): string;
begin
  Result := StringOfChar('-', Width);
end;

end.
