unit LibFines;

interface

{ The fine for the days of delay of a book }
function FineFor(Due, Returned: TDateTime; Teacher: Boolean): Currency;

{ The number that goes on the slip that the bank receives: library (5), reader (6), cents of
  the fine (6) and the two check digits of ISO 7064, modulus 97 }
function SlipNumber(LibraryNumber, ReaderNumber: Integer; Value: Currency): string;
function SlipIsRight(const Slip: string): Boolean;

implementation

uses SysUtils, LibTypes;

const
  FinePerDay = 0.75;
  LongDelay = 30;              { days; after them the fine is the double }
  LargestFine = 90;
  SlipSize = 19;

function FineFor(Due, Returned: TDateTime; Teacher: Boolean): Currency;
var
  Days, Day: Integer;
begin
  Result := 0;
  Days := 0;
  for Day := Trunc(Due) + 1 to Trunc(Returned) do
    if DayOfWeek(Day) <> 1 then
    begin
      Inc(Days);
      if Days > LongDelay then
        Result := Result + FinePerDay * 2
      else
        Result := Result + FinePerDay;
    end;
  { Teachers have three days more. }
  if Teacher and (Days <= 3) then
    Result := 0;
  if Result > LargestFine then
    Result := LargestFine;
end;

{ The number has up to nineteen digits, more than Int64 takes. }
function RestOf97(const Digits: string): Integer;
var
  Value: Extended;
  I: Integer;
begin
  Value := 0;
  for I := 1 to Length(Digits) do
    Value := Value * 10 + Ord(Digits[I]) - Ord('0');
  Result := Trunc(Value - Int(Value / 97) * 97);
end;

function SlipNumber(LibraryNumber, ReaderNumber: Integer; Value: Currency): string;
begin
  if (Value <= 0) or (Value >= 10000) then
    raise ELibraryError.Create('There is nothing to pay with a slip');
  Result := Format('%.5d%.6d%.6d', [LibraryNumber, ReaderNumber, Round(Value * 100)]);
  Result := Result + Format('%.2d', [98 - RestOf97(Result + '00')]);
end;

function SlipIsRight(const Slip: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  if Length(Slip) <> SlipSize then
    Exit;
  for I := 1 to SlipSize do
    if (Slip[I] < '0') or (Slip[I] > '9') then
      Exit;
  Result := RestOf97(Slip) = 1;
end;

end.
