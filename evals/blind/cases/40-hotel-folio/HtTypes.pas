unit HtTypes;

interface

uses SysUtils;

type
  EHotelError = class(Exception);

  TChargeKind = (ckRoom, ckPhone, ckBar, ckLaundry, ckTax, ckPayment);

  TCharge = class
  public
    Day: Integer;
    Kind: TChargeKind;
    Text: string;
    Amount: Currency;
  end;

const
  ChargeNames: array[TChargeKind] of string = ('Room', 'Telephone', 'Bar', 'Laundry',
    'City tax', 'Payment');

function DayOf(Year, Month, Day: Integer): Integer;
function DayText(Day: Integer): string;
function ParseDay(const S: string): Integer;
function MoneyText(Value: Currency): string;
function MoneyCents(Value: Currency): Int64;
function CentsToMoney(Cents: Int64): Currency;

implementation

{ Days are kept as whole numbers, the same as Trunc of a TDateTime }
function DayOf(Year, Month, Day: Integer): Integer;
begin
  Result := Trunc(EncodeDate(Year, Month, Day));
end;

function DayText(Day: Integer): string;
var
  Y, M, D: Word;
begin
  DecodeDate(Day, Y, M, D);
  Result := Format('%.2d.%.2d.%.4d', [D, M, Y]);
end;

function ParseDay(const S: string): Integer;
var
  Y, M, D: Integer;
begin
  D := StrToIntDef(Copy(S, 1, 2), 0);
  M := StrToIntDef(Copy(S, 4, 2), 0);
  Y := StrToIntDef(Copy(S, 7, 4), 0);
  if (Length(S) <> 10) or (D < 1) or (M < 1) or (M > 12) or (Y < 1990) then
    raise EHotelError.CreateFmt('Wrong date: %s', [S]);
  Result := DayOf(Y, M, D);
end;

function MoneyCents(Value: Currency): Int64;
begin
  Result := Round(Value * 100);
end;

function CentsToMoney(Cents: Int64): Currency;
begin
  Result := Cents;
  Result := Result / 100;
end;

function MoneyText(Value: Currency): string;
var
  Cents: Int64;
begin
  Cents := MoneyCents(Value);
  Result := Format('%d.%.2d', [Abs(Cents) div 100, Abs(Cents) mod 100]);
  if Cents < 0 then
    Result := '-' + Result;
end;

end.
