unit BxTicket;

interface

uses Classes, BxShows, BxOrders;

{ One ticket for each seat, for the ticket printer: 42 columns }
procedure PrintTickets(Lines: TStrings; Show: TShow; Order: TOrder);
function PickupCode(Order: TOrder): string;

implementation

uses SysUtils, BxTypes, BxText;

const
  PaperWidth = 42;

{ Six digits and a letter; the letter shows typing mistakes. }
function PickupCode(Order: TOrder): string;
var
  I, Sum: Integer;
begin
  Result := Format('%.3d%.3d', [Order.ShowId mod 1000, Order.Id mod 1000]);
  Sum := 0;
  for I := 1 to Length(Result) do
    Sum := Sum + (Ord(Result[I]) - Ord('0')) * (I + 1);
  Result := Result + Chr(Ord('A') + Sum mod 23);
end;

procedure PrintTickets(Lines: TStrings; Show: TShow; Order: TOrder);
var
  I: Integer;
begin
  for I := 0 to High(Order.Seats) do
  begin
    Lines.Add(PadRight(Show.Title, PaperWidth));
    Lines.Add(PadRight(DateText(Show.Day) + ', ' + Show.Time, PaperWidth));
    Lines.Add(PadRight(Show.Map.Hall.Title, PaperWidth - 12) +
      PadLeft('Seat ' + SeatText(Order.Seats[I]), 12));
    Lines.Add(PadRight(KindTitles[Order.Seats[I].Kind], 10) +
      PadRight(PickupCode(Order), PaperWidth - 22) + PadLeft(CentsText(Order.Seats[I].Cents), 12));
    Lines.Add(StringOfChar('-', PaperWidth));
  end;
end;

end.
