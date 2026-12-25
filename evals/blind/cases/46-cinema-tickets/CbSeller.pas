unit CbSeller;

interface

uses CbTypes, CbHall;

{ The best seats together, near the middle of the room; empty when there are none }
function BestSeats(Hall: THall; Count: Integer): TSeats;
procedure MarkSeats(Hall: THall; const Seats: TSeats; Before, After: TSeatState);

implementation

uses SysUtils;

{ Smaller is better: rows count twice as much as places }
function Distance(Hall: THall; Row, First, Count: Integer): Integer;
var
  N, Left, Right, GoodRow: Integer;
begin
  Left := 0;
  Right := 0;
  for N := 1 to MaxSeats do
    if Hall.States[Row, N] <> ssNone then
    begin
      if Left = 0 then
        Left := N;
      Right := N;
    end;
  GoodRow := (Hall.Rows * 2 + 2) div 3;
  Result := Abs(Row - GoodRow) * 4 + Abs(First * 2 + Count - 1 - Left - Right);
end;

function AllFree(Hall: THall; Row, First, Count: Integer): Boolean;
var
  N: Integer;
begin
  Result := True;
  for N := First to First + Count - 1 do
    if (Hall.States[Row, N] <> ssFree) or (Hall.Kinds[Row, N] <> skNormal) then
      Result := False;
end;

function BestSeats(Hall: THall; Count: Integer): TSeats;
var
  Row, First, I, Value, Best: Integer;
  Found: TSeats;
begin
  Result := nil;
  Best := MaxInt;
  if (Count < 1) or (Count > 10) then
    Exit;
  SetLength(Found, Count);
  for Row := 1 to Hall.Rows do
    for First := 1 to MaxSeats - Count + 1 do
    begin
      if not AllFree(Hall, Row, First, Count) then
        Continue;
      for I := 0 to Count - 1 do
        Found[I] := SeatOf(Row, First + I);
      Value := Distance(Hall, Row, First, Count);
      if Hall.LeavesSingle(Found) then
        Inc(Value, 100);
      if Value < Best then
      begin
        Best := Value;
        Result := Copy(Found, 0, Count);
      end;
    end;
end;

procedure MarkSeats(Hall: THall; const Seats: TSeats; Before, After: TSeatState);
var
  I: Integer;
begin
  for I := 0 to High(Seats) do
    if Hall.States[Seats[I].Row, Seats[I].Number] <> Before then
      raise ECinemaError.CreateFmt('Seat %s is not free', [SeatName(Seats[I])]);
  for I := 0 to High(Seats) do
    Hall.States[Seats[I].Row, Seats[I].Number] := After;
end;

end.
