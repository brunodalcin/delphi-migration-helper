unit BxTypes;

interface

uses SysUtils;

type
  EBoxError = class(Exception);

  TPriceKind = (pkNormal, pkStudent, pkChild, pkFree);
  TOrderState = (osPaid, osCancelled);

  TSeat = record
    Row: Integer;
    Number: Integer;
    Kind: TPriceKind;
    Cents: Integer;
  end;

  TSeats = array of TSeat;

const
  KindLetters: array[TPriceKind] of Char = ('N', 'S', 'C', 'F');
  KindTitles: array[TPriceKind] of string = ('Normal', 'Student', 'Child', 'Guest');
  KindPercents: array[TPriceKind] of Integer = (100, 75, 50, 0);

function KindOfLetter(Letter: Char): TPriceKind;
function SeatText(const Seat: TSeat): string;
function SeatsText(const Seats: TSeats): string;
function TotalOf(const Seats: TSeats): Integer;

implementation

function KindOfLetter(Letter: Char): TPriceKind;
begin
  for Result := Low(TPriceKind) to High(TPriceKind) do
    if KindLetters[Result] = UpCase(Letter) then
      Exit;
  raise EBoxError.CreateFmt('There is no price of kind %s', [Letter]);
end;

{ Rows have letters for the public: row 1 is A. }
function SeatText(const Seat: TSeat): string;
begin
  Result := Chr(Ord('A') + Seat.Row - 1) + IntToStr(Seat.Number);
end;

function SeatsText(const Seats: TSeats): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(Seats) do
  begin
    if I > 0 then
      Result := Result + ', ';
    Result := Result + SeatText(Seats[I]);
  end;
end;

function TotalOf(const Seats: TSeats): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Seats) do
    Inc(Result, Seats[I].Cents);
end;

end.
