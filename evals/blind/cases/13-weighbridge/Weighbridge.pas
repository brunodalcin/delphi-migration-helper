unit Weighbridge;

interface

procedure ClearDay;
function LoadTares(const FileName: string): Boolean;
function KnownTares: Integer;
procedure WeighIn(Number: Integer; const Plate, Product: string; Gross, Price: Extended);
procedure WeighOut(Number: Integer; Tare: Extended);
procedure CloseWithKnownTare(Number: Integer);
function TicketCount: Integer;
function TicketPlate(Number: Integer): string;
function TicketProduct(Number: Integer): string;
function TicketNet(Number: Integer): Extended;
function TicketValue(Number: Integer): Currency;
function TicketFreight(Number, Kilometers: Integer): Currency;
function DayValue: Currency;
procedure SaveDay(const FileName: string);
procedure LoadDay(const FileName: string);

implementation

uses SysUtils, TicketTypes, TicketFile, TareTable, Pricing;

var
  Tickets: TTicketList;

function Find(Number: Integer): PTicketRec;
begin
  Result := Tickets.Find(Number);
  if Result = nil then
    raise EScaleError.CreateFmt('Ticket %d not found', [Number]);
end;

procedure ClearDay;
begin
  Tickets.Clear;
end;

function LoadTares(const FileName: string): Boolean;
begin
  Result := ReadTareFile(FileName);
end;

function KnownTares: Integer;
begin
  Result := TareCount;
end;

procedure WeighIn(Number: Integer; const Plate, Product: string; Gross, Price: Extended);
var
  Rec: TTicketRec;
begin
  if (Gross <= 0) or (Price < 0) then
    raise EScaleError.Create('Invalid weight or price');
  FillChar(Rec, SizeOf(Rec), 0);
  Rec.Number := Number;
  Rec.Plate := CleanPlate(Plate);
  Rec.Product := Copy(Product, 1, 15);
  Rec.Gross := Gross;
  Rec.Price := Price;
  Tickets.Add(Rec);
end;

procedure WeighOut(Number: Integer; Tare: Extended);
var
  Ticket: PTicketRec;
begin
  Ticket := Find(Number);
  if (Tare <= 0) or (Tare >= Ticket^.Gross) then
    raise EScaleError.CreateFmt('Invalid tare in ticket %d', [Number]);
  Ticket^.Tare := Tare;
  Ticket^.Closed := True;
end;

procedure CloseWithKnownTare(Number: Integer);
var
  Kilos: Integer;
begin
  if not FindTare(Find(Number)^.Plate, Kilos) then
    raise EScaleError.CreateFmt('No tare for %s', [Find(Number)^.Plate]);
  WeighOut(Number, Kilos);
end;

function TicketCount: Integer;
begin
  Result := Tickets.Count;
end;

function TicketPlate(Number: Integer): string;
begin
  Result := Find(Number)^.Plate;
end;

function TicketProduct(Number: Integer): string;
begin
  Result := Find(Number)^.Product;
end;

function TicketNet(Number: Integer): Extended;
begin
  Result := NetWeight(Find(Number));
end;

function TicketValue(Number: Integer): Currency;
begin
  Result := LoadValue(TicketNet(Number), Find(Number)^.Price);
end;

function TicketFreight(Number, Kilometers: Integer): Currency;
begin
  Result := FreightValue(TicketNet(Number), Kilometers);
end;

function DayValue: Currency;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Tickets.Count - 1 do
    if Tickets[I]^.Closed then
      Result := Result + TicketValue(Tickets[I]^.Number);
end;

procedure SaveDay(const FileName: string);
begin
  WriteTickets(FileName, Tickets);
end;

procedure LoadDay(const FileName: string);
begin
  ReadTickets(FileName, Tickets);
end;

initialization
  Tickets := TTicketList.Create;

finalization
  Tickets.Free;

end.
