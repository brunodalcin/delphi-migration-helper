unit AuText;

interface

function TakeField(var Line: string): string;
function Left(const S: string; Width: Integer): string;
function Right(const S: string; Width: Integer): string;
function Money(Value: Currency): string;
function MoneyOfWhole(Value: Integer): string;

implementation

uses SysUtils;

function TakeField(var Line: string): string;
var
  P: Integer;
begin
  P := Pos(#9, Line);
  if P = 0 then
    P := Length(Line) + 1;
  Result := Trim(Copy(Line, 1, P - 1));
  Delete(Line, 1, P);
end;

function Left(const S: string; Width: Integer): string;
begin
  Result := Copy(S, 1, Width);
  Result := Result + StringOfChar(' ', Width - Length(Result));
end;

function Right(const S: string; Width: Integer): string;
begin
  Result := StringOfChar(' ', Width - Length(S)) + S;
end;

{ 12345 becomes 12,345 on any Windows }
function MoneyOfWhole(Value: Integer): string;
var
  P: Integer;
begin
  Result := IntToStr(Value);
  P := Length(Result) - 2;
  while P > 1 do
  begin
    Insert(',', Result, P);
    Dec(P, 3);
  end;
end;

function Money(Value: Currency): string;
var
  Cents: Int64;
begin
  Cents := Round(Value * 100);
  Result := MoneyOfWhole(Cents div 100) + Format('.%.2d', [Cents mod 100]);
end;

end.
