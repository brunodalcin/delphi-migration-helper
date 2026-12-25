unit PayMoney;

interface

function RoundCents(Value: Currency): Currency;
function PercentOf(Value, Percent: Currency): Currency;
function PerHour(Rate: Currency; Minutes: Integer; Percent: Integer): Currency;
function CentsOf(Value: Currency): Int64;
function MoneyText(Value: Currency): string;
function ParseMoney(const Text: string): Currency;
function PadZero(Value: Int64; Width: Integer): string;
function PadRight(const Text: string; Width: Integer): string;
function PadLeft(const Text: string; Width: Integer): string;

implementation

uses SysUtils, PayTypes;

function CentsOf(Value: Currency): Int64;
var
  Units: Int64;
begin
  { A Currency holds ten thousandths. Half a cent goes up. }
  Units := Round(Value * 10000);
  if Units >= 0 then
    Result := (Units + 50) div 100
  else
    Result := -((-Units + 50) div 100);
end;

function RoundCents(Value: Currency): Currency;
begin
  Result := CentsOf(Value);
  Result := Result / 100;
end;

function PercentOf(Value, Percent: Currency): Currency;
begin
  Result := RoundCents(Value * Percent / 100);
end;

function PerHour(Rate: Currency; Minutes: Integer; Percent: Integer): Currency;
begin
  Result := Rate * Minutes / 60;
  Result := RoundCents(Result * Percent / 100);
end;

function MoneyText(Value: Currency): string;
var
  Cents: Int64;
  Whole, Fraction: string;
  I: Integer;
begin
  Cents := CentsOf(Value);
  Fraction := PadZero(Abs(Cents) mod 100, 2);
  Whole := IntToStr(Abs(Cents) div 100);
  I := Length(Whole) - 2;
  while I > 1 do
  begin
    Insert(',', Whole, I);
    Dec(I, 3);
  end;
  Result := Whole + '.' + Fraction;
  if Cents < 0 then
    Result := '-' + Result;
end;

function ParseMoney(const Text: string): Currency;
var
  I, Scale: Integer;
  Value: Int64;
  Negative, Point: Boolean;
  Clean: string;
begin
  Clean := Trim(Text);
  if Clean = '' then
    raise EPayError.Create('Amount expected');
  Negative := Clean[1] = '-';
  if Negative then
    Delete(Clean, 1, 1);
  Value := 0;
  Scale := 0;
  Point := False;
  for I := 1 to Length(Clean) do
    case Clean[I] of
      '0'..'9':
        begin
          if Point then
            Inc(Scale);
          if Scale <= 4 then
            Value := Value * 10 + Ord(Clean[I]) - Ord('0');
        end;
      '.':
        begin
          if Point then
            raise EPayError.CreateFmt('Invalid amount "%s"', [Text]);
          Point := True;
        end;
    else
      raise EPayError.CreateFmt('Invalid amount "%s"', [Text]);
    end;
  while Scale < 4 do
  begin
    Value := Value * 10;
    Inc(Scale);
  end;
  if Negative then
    Value := -Value;
  Result := Value;
  Result := Result / 10000;
end;

function PadZero(Value: Int64; Width: Integer): string;
begin
  Result := IntToStr(Value);
  if Length(Result) > Width then
    raise EPayError.CreateFmt('%s does not fit in %d digits', [Result, Width]);
  Result := StringOfChar('0', Width - Length(Result)) + Result;
end;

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

end.
