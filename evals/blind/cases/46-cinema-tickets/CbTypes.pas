unit CbTypes;

interface

uses SysUtils;

const
  MaxRows = 20;
  MaxSeats = 30;

type
  ECinemaError = class(Exception);

  TSeatState = (ssNone, ssFree, ssHeld, ssSold, ssBlocked);

  TSeatKind = (skNormal, skWheelchair, skSofa);

  TTicketKind = (tkFull, tkHalf, tkMember, tkInvited);

  TSeat = record
    Row: Integer;
    Number: Integer;
  end;

  TSeats = array of TSeat;

const
  TicketNames: array[TTicketKind] of string = ('full', 'half', 'member', 'invited');

function SeatOf(Row, Number: Integer): TSeat;
function SeatName(const Seat: TSeat): string;
function ParseSeat(const S: string): TSeat;
function ParseSeats(const S: string): TSeats;
function SeatNames(const Seats: TSeats): string;
function TicketKindOf(const Name: string): TTicketKind;

implementation

function SeatOf(Row, Number: Integer): TSeat;
begin
  Result.Row := Row;
  Result.Number := Number;
end;

{ Row 1 is A }
function SeatName(const Seat: TSeat): string;
begin
  Result := Chr(Ord('A') + Seat.Row - 1) + IntToStr(Seat.Number);
end;

function ParseSeat(const S: string): TSeat;
var
  Text: string;
begin
  Text := UpperCase(Trim(S));
  Result.Row := 0;
  Result.Number := 0;
  if Length(Text) >= 2 then
  begin
    Result.Row := Ord(Text[1]) - Ord('A') + 1;
    Result.Number := StrToIntDef(Copy(Text, 2, 2), 0);
  end;
  if (Result.Row < 1) or (Result.Row > MaxRows) or (Result.Number < 1) or
    (Result.Number > MaxSeats) then
    raise ECinemaError.CreateFmt('Wrong seat: %s', [S]);
end;

{ Seats are separated by spaces }
function ParseSeats(const S: string): TSeats;
var
  Rest: string;
  P, Count: Integer;
begin
  Result := nil;
  Count := 0;
  Rest := Trim(S);
  while Rest <> '' do
  begin
    P := Pos(' ', Rest);
    if P = 0 then
      P := Length(Rest) + 1;
    Inc(Count);
    SetLength(Result, Count);
    Result[Count - 1] := ParseSeat(Copy(Rest, 1, P - 1));
    Rest := TrimLeft(Copy(Rest, P, MaxInt));
  end;
end;

function SeatNames(const Seats: TSeats): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(Seats) do
  begin
    if I > 0 then
      Result := Result + ' ';
    Result := Result + SeatName(Seats[I]);
  end;
end;

function TicketKindOf(const Name: string): TTicketKind;
var
  Kind: TTicketKind;
begin
  for Kind := Low(TTicketKind) to High(TTicketKind) do
    if SameText(TicketNames[Kind], Name) then
    begin
      Result := Kind;
      Exit;
    end;
  raise ECinemaError.CreateFmt('Unknown ticket: %s', [Name]);
end;

end.
