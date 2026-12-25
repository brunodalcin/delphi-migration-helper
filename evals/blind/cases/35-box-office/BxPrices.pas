unit BxPrices;

interface

uses BxTypes, BxShows;

const
  GroupSize = 10;
  GroupPercent = 10;

{ Finds seats side by side in a zone: the row in front wins, then the place nearest to the
  middle. The result is empty when there are none. }
function FindBest(Show: TShow; Zone: Char; Count: Integer): TSeats;
{ Puts a price on each seat. Kinds has one letter for each seat; the last one goes on. }
procedure PutPrices(Show: TShow; var Seats: TSeats; const Kinds: string);

implementation

function FreeRun(Show: TShow; Row, First, Count: Integer): Boolean;
var
  Number: Integer;
begin
  Result := False;
  for Number := First to First + Count - 1 do
    if Show.Map.IsTaken(Row, Number) then
      Exit;
  Result := True;
end;

function FindBest(Show: TShow; Zone: Char; Count: Integer): TSeats;
var
  Row, First, Best, Distance, BestDistance, I: Integer;
begin
  Result := nil;
  for Row := 1 to Show.Map.Hall.RowCount do
  begin
    if Show.Map.Hall.ZoneOfRow(Row) <> Zone then
      Continue;
    Best := 0;
    BestDistance := MaxInt;
    for First := 1 to Show.Map.Hall.RowSize - Count + 1 do
    begin
      Distance := Abs(Show.Map.Hall.Offset(First) + Show.Map.Hall.Offset(First + Count - 1));
      if (Distance < BestDistance) and FreeRun(Show, Row, First, Count) then
      begin
        Best := First;
        BestDistance := Distance;
      end;
    end;
    if Best = 0 then
      Continue;
    SetLength(Result, Count);
    for I := 0 to Count - 1 do
    begin
      Result[I].Row := Row;
      Result[I].Number := Best + I;
    end;
    Exit;
  end;
end;

procedure PutPrices(Show: TShow; var Seats: TSeats; const Kinds: string);
var
  I, Price: Integer;
  Letter: Char;
begin
  Letter := KindLetters[pkNormal];
  for I := 0 to High(Seats) do
  begin
    if I < Length(Kinds) then
      Letter := Kinds[I + 1];
    Seats[I].Kind := KindOfLetter(Letter);
    Price := Show.PriceOf(Show.Map.Hall.ZoneOfRow(Seats[I].Row));
    Price := Price * KindPercents[Seats[I].Kind] div 100;
    if Length(Seats) >= GroupSize then
      Price := Price - Price * GroupPercent div 100;
    Seats[I].Cents := Price;
  end;
end;

end.
