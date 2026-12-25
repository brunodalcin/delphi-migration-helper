unit NumWords;

interface

function AmountInWords(Amount: Currency): string;

implementation

uses SysUtils;

const
  Units: array[0..19] of string = ('zero', 'one', 'two', 'three', 'four', 'five', 'six',
    'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve', 'thirteen', 'fourteen', 'fifteen',
    'sixteen', 'seventeen', 'eighteen', 'nineteen');
  Tens: array[2..9] of string = ('twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy',
    'eighty', 'ninety');
  Scales: array[0..3] of string = ('', ' thousand', ' million', ' billion');

procedure SplitAmount(Amount: Currency; out Whole, Cents: string);
var
  Rec: TFloatRec;
  I: Integer;
  Digits: string;
begin
  FloatToDecimal(Rec, Amount, fvCurrency, 18, 2);
  Digits := '';
  for I := 0 to High(Rec.Digits) do
  begin
    if Ord(Rec.Digits[I]) = 0 then
      Break;
    Digits := Digits + Chr(Ord(Rec.Digits[I]));
  end;
  while Length(Digits) < Rec.Exponent + 2 do
    Digits := Digits + '0';
  for I := Rec.Exponent to 0 do
    Digits := '0' + Digits;
  if Rec.Exponent < 1 then
  begin
    Whole := '0';
    Cents := Copy(Digits, 2, 2);
  end
  else
  begin
    Whole := Copy(Digits, 1, Rec.Exponent);
    Cents := Copy(Digits, Rec.Exponent + 1, 2);
  end;
end;

function GroupInWords(Value: Integer): string;
begin
  Result := '';
  if Value >= 100 then
  begin
    Result := Units[Value div 100] + ' hundred';
    Value := Value mod 100;
    if Value > 0 then
      Result := Result + ' and ';
  end;
  if Value >= 20 then
  begin
    Result := Result + Tens[Value div 10];
    if Value mod 10 > 0 then
      Result := Result + '-' + Units[Value mod 10];
  end
  else if Value > 0 then
    Result := Result + Units[Value];
end;

function AmountInWords(Amount: Currency): string;
var
  Whole, Cents, Part: string;
  Scale: Integer;
begin
  SplitAmount(Amount, Whole, Cents);
  Result := '';
  Scale := 0;
  while Whole <> '' do
  begin
    Part := Copy(Whole, Length(Whole) - 2, 3);
    if Length(Whole) <= 3 then
    begin
      Part := Whole;
      Whole := '';
    end
    else
      Delete(Whole, Length(Whole) - 2, 3);
    Part := GroupInWords(StrToInt(Part));
    if Part <> '' then
    begin
      if Result <> '' then
        Result := ' ' + Result;
      Result := Part + Scales[Scale] + Result;
    end;
    Inc(Scale);
  end;
  if Result = '' then
    Result := Units[0];
  Result := Result + ' and ' + Cents + '/100';
end;

end.
