unit ParkGarage;

interface

{ Moments are texts such as 200605011230. Amounts are in cents. }
procedure OpenGarage(Number, Places: Integer; const TariffFile, PermitFile, CouponFile, JournalFile,
  GateFile: string);
procedure CloseGarage;
function CarIn(Lane: Integer; const Plate, Moment: string): string;
function PriceOfTicket(const Ticket, Coupon, Moment: string): Integer;
procedure PayTicket(const Ticket, Coupon, Moment: string);
procedure CarOut(Lane: Integer; const Ticket, Moment: string);
function LostTicket(Lane: Integer; const Plate, Moment, Note: string): Integer;
function DisplayRow(Row: Integer): string;
function FreePlaces: Integer;
function CarsInside: string;
function DayText(const Day: string): string;

implementation

uses SysUtils, Classes, PkTypes, PkClock, PkTariff, PkTicket, PkPermits, PkStays, PkCoupons, PkGate,
  PkDisplay, PkJournal, PkDayClose;

const
  TimeToLeave = 15;     { minutes between the pay machine and the barrier }

var
  GarageNumber, PlaceCount, LastSerial: Integer;
  Tariff: TTariff;
  Permits: TPermitList;
  Coupons: TCouponBook;
  Stays: TStayTable;
  Gate: TGateLink;
  Display: TDisplay;
  Journal: TJournal;

procedure NeedOpen;
begin
  if Stays = nil then
    raise EGarageError.Create('The garage is not open');
end;

procedure CloseGarage;
begin
  FreeAndNil(Journal);
  FreeAndNil(Display);
  FreeAndNil(Gate);
  FreeAndNil(Stays);
  FreeAndNil(Coupons);
  FreeAndNil(Permits);
  FreeAndNil(Tariff);
end;

procedure OpenGarage(Number, Places: Integer; const TariffFile, PermitFile, CouponFile, JournalFile,
  GateFile: string);
begin
  CloseGarage;
  GarageNumber := Number;
  PlaceCount := Places;
  LastSerial := 0;
  Tariff := TTariff.Create;
  Permits := TPermitList.Create;
  Coupons := TCouponBook.Create;
  Stays := TStayTable.Create;
  Gate := TGateLink.Create(GateFile);
  Display := TDisplay.Create;
  Journal := TJournal.Create(JournalFile);
  Tariff.LoadFromFile(TariffFile);
  Permits.LoadFromFile(PermitFile);
  Coupons.LoadFromFile(CouponFile);
end;

procedure Note(Kind: TEntryKind; const Moment: string; Serial: Integer; const Plate: string;
  Amount: TCents; const Text: string);
var
  Entry: TJournalEntry;
begin
  Entry.Stamp := Moment;
  Entry.Kind := Kind;
  Entry.Serial := Serial;
  Entry.Plate := CleanPlate(Plate);
  Entry.Amount := Amount;
  Entry.Note := Text;
  Journal.Write(Entry);
end;

function FreePlaces: Integer;
begin
  NeedOpen;
  Result := PlaceCount - Stays.Count;
end;

{ Returns the code of the ticket. Cars with a permit get one too, but do not pay. }
function CarIn(Lane: Integer; const Plate, Moment: string): string;
var
  Permit: TPermit;
begin
  NeedOpen;
  if FreePlaces = 0 then
  begin
    Gate.ShowMessage(Lane, 'Full');
    raise EGarageError.Create('The garage is full');
  end;
  if (Plate <> '') and (Stays.FindPlate(Plate) <> nil) then
    raise EGarageError.CreateFmt('The car %s is inside', [Plate]);
  Inc(LastSerial);
  Stays.Insert(TCarStay.Create(LastSerial, Plate, MomentOf(Moment)));
  Permit := Permits.Find(Plate);
  if (Permit <> nil) and Permit.ValidOn(Moment) then
  begin
    Gate.ShowMessage(Lane, 'Hello ' + Permit.Holder);
    Note(ekPermit, Moment, LastSerial, Plate, 0, Permit.Holder);
  end
  else
    Note(ekIn, Moment, LastSerial, Plate, 0, '');
  Gate.OpenBarrier(Lane);
  Gate.ShowCount(Lane, FreePlaces);
  Result := TicketCode(GarageNumber, LastSerial);
end;

function StayOfTicket(const Ticket: string): TCarStay;
begin
  NeedOpen;
  Result := Stays.FindSerial(SerialOf(GarageNumber, Ticket));
  if Result = nil then
    raise EGarageError.CreateFmt('The car of ticket %s has left', [Ticket]);
end;

function HasPermit(Stay: TCarStay; const Moment: string): Boolean;
var
  Permit: TPermit;
begin
  Permit := Permits.Find(Stay.Plate);
  Result := (Permit <> nil) and Permit.ValidOn(Moment);
end;

function PriceOf(Stay: TCarStay; const Coupon, Moment: string): TCents;
var
  Finish: Integer;
begin
  Result := 0;
  if HasPermit(Stay, Moment) then
    Exit;
  Finish := MomentOf(Moment) - Coupons.FreeMinutes(Coupon);
  if Finish < Stay.Arrival then
    Finish := Stay.Arrival;
  Result := Coupons.Reduce(Coupon, Tariff.PriceOf(Stay.Arrival, Finish)) - Stay.Paid;
  if Result < 0 then
    Result := 0;
end;

function PriceOfTicket(const Ticket, Coupon, Moment: string): Integer;
var
  Stay: TCarStay;
begin
  Stay := StayOfTicket(Ticket);
  Result := PriceOf(Stay, Coupon, Moment);
  Display.Clear;
  Display.ShowPair(0, 'Time', DurationText(MomentOf(Moment) - Stay.Arrival));
  Display.ShowPair(1, 'To pay', CentsText(Result));
end;

procedure PayTicket(const Ticket, Coupon, Moment: string);
var
  Stay: TCarStay;
  Price: TCents;
begin
  Stay := StayOfTicket(Ticket);
  Price := PriceOf(Stay, Coupon, Moment);
  if Coupon <> '' then
    Coupons.Use(Coupon);
  Stay.Pay(Price, MomentOf(Moment) + TimeToLeave);
  Note(ekPaid, Moment, Stay.Serial, Stay.Plate, Price, Coupon);
  Display.Clear;
  Display.ShowLeft(0, 'Thank you');
  Display.ShowPair(1, 'Leave before', Copy(StampOf(Stay.PaidUntil), 9, 4));
end;

procedure CarOut(Lane: Integer; const Ticket, Moment: string);
var
  Stay: TCarStay;
begin
  Stay := StayOfTicket(Ticket);
  if (MomentOf(Moment) > Stay.PaidUntil) and (PriceOf(Stay, '', Moment) > 0) then
  begin
    Gate.ShowMessage(Lane, 'Please pay first');
    raise EGarageError.CreateFmt('Ticket %s is not paid', [Ticket]);
  end;
  Note(ekOut, Moment, Stay.Serial, Stay.Plate, 0, '');
  Stays.Remove(Stay);
  Gate.OpenBarrier(Lane);
end;

{ Returns what the driver has to pay. }
function LostTicket(Lane: Integer; const Plate, Moment, Note: string): Integer;
var
  Stay: TCarStay;
begin
  NeedOpen;
  Stay := Stays.FindPlate(Plate);
  if Stay = nil then
    raise EGarageError.CreateFmt('The car %s is not inside', [Plate]);
  Result := Tariff.LostPrice;
  if PriceOf(Stay, '', Moment) > Result then
    Result := PriceOf(Stay, '', Moment);
  ParkGarage.Note(ekLost, Moment, Stay.Serial, Stay.Plate, Result, Note);
  Stays.Remove(Stay);
  Gate.OpenBarrier(Lane);
end;

function DisplayRow(Row: Integer): string;
begin
  NeedOpen;
  Result := Display.RowText(Row);
end;

{ One line for each car, the one that has waited longest first }
function CarsInside: string;
var
  I: Integer;
begin
  NeedOpen;
  Result := '';
  for I := 0 to Stays.Count - 1 do
    Result := Result + Format('%d %s %s'#13#10, [Stays[I].Serial, StampOf(Stays[I].Arrival),
      Stays[I].Plate]);
end;

function DayText(const Day: string): string;
var
  Lines: TStringList;
begin
  NeedOpen;
  Lines := TStringList.Create;
  try
    PrintTotals(Lines, Day, TotalsOf(Journal, Day));
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

initialization

finalization
  CloseGarage;

end.
