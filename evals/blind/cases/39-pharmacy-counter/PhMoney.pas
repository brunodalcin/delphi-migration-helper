unit PhMoney;

interface

function ParseMoney(const S: string): Currency;
function MoneyText(Value: Currency): string;
function MoneyCents(Value: Currency): Int64;
function PartOf(Value: Currency; Percent: Integer): Currency;

implementation

uses SysUtils, PhTypes;

function MoneyCents(Value: Currency): Int64;
begin
  Result := Round(Value * 100);
end;

{ Always with a point, on any Windows }
function ParseMoney(const S: string): Currency;
var
  P, Cents: Integer;
  Whole, Fraction: string;
begin
  P := Pos('.', S);
  if P = 0 then
    P := Length(S) + 1;
  Whole := Trim(Copy(S, 1, P - 1));
  Fraction := Trim(Copy(S, P + 1, 2));
  while Length(Fraction) < 2 do
    Fraction := Fraction + '0';
  Cents := StrToIntDef(Fraction, -1);
  if (Cents < 0) or (StrToIntDef(Whole, -1) < 0) then
    raise EPharmacyError.CreateFmt('Wrong price: %s', [S]);
  Result := StrToInt(Whole);
  Result := Result + Cents / 100;
end;

function MoneyText(Value: Currency): string;
var
  Cents: Int64;
begin
  Cents := MoneyCents(Value);
  Result := Format('%d.%.2d', [Cents div 100, Abs(Cents mod 100)]);
end;

{ Half a cent goes up }
function PartOf(Value: Currency; Percent: Integer): Currency;
var
  Cents: Int64;
begin
  Cents := (MoneyCents(Value) * Percent + 50) div 100;
  Result := Cents;
  Result := Result / 100;
end;

end.
