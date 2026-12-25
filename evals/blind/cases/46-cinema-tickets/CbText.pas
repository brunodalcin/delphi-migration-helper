unit CbText;

interface

function NextPart(var S: string; Separator: Char): string;
function CentsOf(const S: string): Currency;
function MoneyText(Value: Currency): string;
function PadRight(const S: string; Width: Integer): string;
function PadLeft(const S: string; Width: Integer): string;
function Zeros(Value, Width: Integer): string;
function DayText(Day: Integer): string;

implementation

uses SysUtils, CbTypes;

function NextPart(var S: string; Separator: Char): string;
var
  P: Integer;
begin
  P := Pos(Separator, S);
  if P = 0 then
    P := Length(S) + 1;
  Result := Trim(Copy(S, 1, P - 1));
  Delete(S, 1, P);
end;

function CentsOf(const S: string): Currency;
var
  Cents: Integer;
begin
  Cents := StrToIntDef(S, -1);
  if Cents < 0 then
    raise ECinemaError.CreateFmt('Wrong price: %s', [S]);
  Result := Cents;
  Result := Result / 100;
end;

function MoneyText(Value: Currency): string;
var
  Cents: Int64;
begin
  Cents := Round(Value * 100);
  Result := Format('%d.%.2d', [Cents div 100, Cents mod 100]);
end;

function PadRight(const S: string; Width: Integer): string;
begin
  Result := Copy(S, 1, Width);
  Result := Result + StringOfChar(' ', Width - Length(Result));
end;

function PadLeft(const S: string; Width: Integer): string;
begin
  Result := StringOfChar(' ', Width - Length(S)) + S;
end;

function Zeros(Value, Width: Integer): string;
begin
  Result := IntToStr(Value);
  Result := StringOfChar('0', Width - Length(Result)) + Result;
end;

function DayText(Day: Integer): string;
var
  Y, M, D: Word;
begin
  DecodeDate(Day, Y, M, D);
  Result := Format('%.2d/%.2d/%.4d', [D, M, Y]);
end;

end.
