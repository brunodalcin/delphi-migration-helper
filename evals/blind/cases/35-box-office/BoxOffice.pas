unit BoxOffice;

interface

procedure OpenBoxOffice(const HallFile, ShowFile: string);
procedure CloseBoxOffice;
function FreeSeats(ShowId: Integer): Integer;
{ One line for each row: a dot for a free seat, # for one that is taken }
function SeatPlan(ShowId: Integer): string;
{ Kinds: N normal, S student, C child, F free, one letter for each seat }
function SellBest(ShowId: Integer; const Buyer, Email, Zone: string; Count: Integer;
  const Kinds: string): Integer;
{ Seats such as "B4 B5" }
function SellSeats(ShowId: Integer; const Buyer, Email, Seats, Kinds: string): Integer;
procedure CancelOrder(OrderId: Integer);
function OrderCents(OrderId: Integer): Integer;
function OrderSeats(OrderId: Integer): string;
function OrderBuyer(OrderId: Integer): string;
function TicketText(OrderId: Integer): string;
function MailText(OrderId: Integer): string;
function SettlementText(ShowId: Integer): string;
procedure SaveSeats(ShowId: Integer; const FileName: string);
procedure LoadSeats(ShowId: Integer; const FileName: string);
procedure SaveOrders(const FileName: string);
function LoadOrders(const FileName: string): Integer;

implementation

uses SysUtils, Classes, BxTypes, BxText, BxHalls, BxSeats, BxShows, BxPrices, BxOrders, BxArchive,
  BxTicket, BxMail, BxSettle;

var
  Halls: THallList;
  Shows: TShowList;
  Orders: TOrderList;

procedure CloseBoxOffice;
begin
  FreeAndNil(Orders);
  FreeAndNil(Shows);
  FreeAndNil(Halls);
end;

procedure OpenBoxOffice(const HallFile, ShowFile: string);
begin
  CloseBoxOffice;
  Halls := THallList.Create;
  Shows := TShowList.Create;
  Orders := TOrderList.Create;
  Halls.LoadFromFile(HallFile);
  Shows.LoadFromFile(ShowFile, Halls);
end;

function ShowOf(Id: Integer): TShow;
begin
  if Shows = nil then
    raise EBoxError.Create('The box office is closed');
  Result := Shows.Find(Id);
end;

function OrderOf(Id: Integer): TOrder;
begin
  if Orders = nil then
    raise EBoxError.Create('The box office is closed');
  Result := Orders.Find(Id);
end;

function FreeSeats(ShowId: Integer): Integer;
begin
  Result := ShowOf(ShowId).Map.FreeCount;
end;

function SeatPlan(ShowId: Integer): string;
var
  Map: TSeatMap;
  Row, Number: Integer;
begin
  Map := ShowOf(ShowId).Map;
  Result := '';
  for Row := 1 to Map.Hall.RowCount do
  begin
    for Number := 1 to Map.Hall.RowSize do
      if Map.IsTaken(Row, Number) then
        Result := Result + '#'
      else
        Result := Result + '.';
    Result := Result + #13#10;
  end;
end;

function Sell(Show: TShow; const Buyer, Email: string; Seats: TSeats; const Kinds: string): Integer;
var
  Order: TOrder;
  I: Integer;
begin
  PutPrices(Show, Seats, Kinds);
  for I := 0 to High(Seats) do
    if Show.Map.IsTaken(Seats[I].Row, Seats[I].Number) then
      raise EBoxError.CreateFmt('Seat %s is taken', [SeatText(Seats[I])]);
  Order := Orders.New(Show.Id, Buyer, Email);
  Order.Seats := Seats;
  for I := 0 to High(Seats) do
    Show.Map.Take(Seats[I].Row, Seats[I].Number);
  Result := Order.Id;
end;

function SellBest(ShowId: Integer; const Buyer, Email, Zone: string; Count: Integer;
  const Kinds: string): Integer;
var
  Seats: TSeats;
begin
  if (Length(Zone) <> 1) or (Count < 1) then
    raise EBoxError.Create('Choose one zone and one seat at least');
  Seats := FindBest(ShowOf(ShowId), UpCase(Zone[1]), Count);
  if Seats = nil then
    raise EBoxError.CreateFmt('There are no %d seats together in zone %s', [Count, Zone]);
  Result := Sell(ShowOf(ShowId), Buyer, Email, Seats, Kinds);
end;

function SellSeats(ShowId: Integer; const Buyer, Email, Seats, Kinds: string): Integer;
var
  List: TStringList;
  Chosen: TSeats;
  I: Integer;
begin
  List := TStringList.Create;
  try
    List.CommaText := UpperCase(Seats);
    SetLength(Chosen, List.Count);
    for I := 0 to List.Count - 1 do
    begin
      Chosen[I].Row := Ord(List[I][1]) - Ord('A') + 1;
      Chosen[I].Number := StrToInt(Copy(List[I], 2, 3));
      if not ShowOf(ShowId).Map.Hall.Contains(Chosen[I].Row, Chosen[I].Number) then
        raise EBoxError.CreateFmt('There is no seat %s', [List[I]]);
    end;
  finally
    List.Free;
  end;
  Result := Sell(ShowOf(ShowId), Buyer, Email, Chosen, Kinds);
end;

procedure CancelOrder(OrderId: Integer);
var
  Order: TOrder;
  I: Integer;
begin
  Order := OrderOf(OrderId);
  if Order.State = osCancelled then
    raise EBoxError.CreateFmt('Order %d was cancelled before', [OrderId]);
  Order.State := osCancelled;
  for I := 0 to High(Order.Seats) do
    ShowOf(Order.ShowId).Map.Release(Order.Seats[I].Row, Order.Seats[I].Number);
end;

function OrderCents(OrderId: Integer): Integer;
begin
  Result := OrderOf(OrderId).Total;
end;

function OrderSeats(OrderId: Integer): string;
begin
  Result := SeatsText(OrderOf(OrderId).Seats);
end;

function OrderBuyer(OrderId: Integer): string;
begin
  Result := OrderOf(OrderId).Buyer;
end;

function TicketText(OrderId: Integer): string;
var
  Lines: TStringList;
begin
  Lines := TStringList.Create;
  try
    PrintTickets(Lines, ShowOf(OrderOf(OrderId).ShowId), OrderOf(OrderId));
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

function MailText(OrderId: Integer): string;
begin
  Result := BuildMail(ShowOf(OrderOf(OrderId).ShowId), OrderOf(OrderId));
end;

function SettlementText(ShowId: Integer): string;
var
  Lines: TStringList;
begin
  Lines := TStringList.Create;
  try
    PrintSettlement(Lines, ShowOf(ShowId), Orders);
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

procedure SaveSeats(ShowId: Integer; const FileName: string);
begin
  ShowOf(ShowId).Map.SaveToFile(FileName);
end;

procedure LoadSeats(ShowId: Integer; const FileName: string);
begin
  ShowOf(ShowId).Map.LoadFromFile(FileName);
end;

procedure SaveOrders(const FileName: string);
begin
  if Orders = nil then
    raise EBoxError.Create('The box office is closed');
  SaveOrderFile(FileName, Orders);
end;

{ Returns the number of orders in the file. The seats come with LoadSeats. }
function LoadOrders(const FileName: string): Integer;
begin
  if Orders = nil then
    raise EBoxError.Create('The box office is closed');
  LoadOrderFile(FileName, Orders);
  Result := Orders.Count;
end;

initialization

finalization
  CloseBoxOffice;

end.
