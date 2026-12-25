unit HtDesk;

interface

procedure OpenHotel(const Name, Today, JournalFile: string; HotelKey: Integer);
procedure CloseHotel;
procedure LoadRooms(const FileName: string);
procedure SetRoomRate(const Category: string; Amount: Currency);
procedure SetWeekendPercent(Percent: Integer);
procedure AddSeason(const FirstDay, LastDay: string; Percent: Integer);
{ Returns the locator of the stay }
function CheckIn(Room: Integer; const Guest, Company: string; Guests, Nights: Integer): string;
function KeyCard(Room: Integer): string;
function KeyOpens(const Card: string; Room: Integer; const Day: string): Boolean;
function ValidLocator(const Locator: string): Boolean;
procedure AddCharge(Room: Integer; const Kind, Text: string; Amount: Currency);
procedure Pay(Room: Integer; const Text: string; Amount: Currency);
function ImportCalls(const FileName: string): Integer;
function BalanceOf(Room: Integer): Currency;
{ Charges the night to every room and goes to the next day }
procedure CloseDay;
function BillText(Room: Integer): string;
procedure SaveBill(Room: Integer; const FileName: string);
procedure SaveHouseList(const FileName: string);
procedure CheckOut(Room: Integer);
function JournalTotal(const Day: string): Currency;
function ExportJournal(const Day: string): Integer;

implementation

uses SysUtils, Classes, HtTypes, HtRooms, HtRates, HtLocator, HtFolio, HtPhones, HtKeyCard,
  HtBill, HtJournal;

const
  CityTax = 1.50;

var
  HotelName: string;
  Key, Today, Sequence: Integer;
  Rooms: TRoomList;
  Rates: TRateTable;
  Journal: TJournal;
  Folios: TList;

procedure NeedOpen;
begin
  if Rooms = nil then
    raise EHotelError.Create('The hotel is not open');
end;

procedure CloseHotel;
var
  I: Integer;
begin
  for I := 0 to Folios.Count - 1 do
    TFolio(Folios[I]).Free;
  Folios.Clear;
  FreeAndNil(Journal);
  FreeAndNil(Rates);
  FreeAndNil(Rooms);
end;

procedure OpenHotel(const Name, Today, JournalFile: string; HotelKey: Integer);
begin
  CloseHotel;
  HotelName := Name;
  HtDesk.Today := ParseDay(Today);
  Key := HotelKey;
  Sequence := 0;
  Rooms := TRoomList.Create;
  Rates := TRateTable.Create;
  Journal := TJournal.Create(JournalFile);
end;

procedure LoadRooms(const FileName: string);
begin
  NeedOpen;
  Rooms.LoadFromFile(FileName);
end;

procedure SetRoomRate(const Category: string; Amount: Currency);
begin
  NeedOpen;
  Rates.SetRate(Category, Amount);
end;

procedure SetWeekendPercent(Percent: Integer);
begin
  NeedOpen;
  Rates.WeekendPercent := Percent;
end;

procedure AddSeason(const FirstDay, LastDay: string; Percent: Integer);
begin
  NeedOpen;
  Rates.AddSeason(ParseDay(FirstDay), ParseDay(LastDay), Percent);
end;

function FindFolio(Room: Integer): TFolio;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Folios.Count - 1 do
    if TFolio(Folios[I]).Room = Room then
      Result := TFolio(Folios[I]);
end;

function FolioOf(Room: Integer): TFolio;
begin
  Result := FindFolio(Room);
  if Result = nil then
    raise EHotelError.CreateFmt('Room %d is empty', [Room]);
end;

function CompareFolios(Item1, Item2: Pointer): Integer;
begin
  Result := TFolio(Item1).Room - TFolio(Item2).Room;
end;

function CheckIn(Room: Integer; const Guest, Company: string; Guests, Nights: Integer): string;
var
  Folio: TFolio;
begin
  NeedOpen;
  if Guests > Rooms.Get(Room).Beds then
    raise EHotelError.CreateFmt('Room %d is too small', [Room]);
  if FindFolio(Room) <> nil then
    raise EHotelError.CreateFmt('Room %d is taken', [Room]);
  Inc(Sequence);
  Folio := TFolio.Create;
  Folio.Room := Room;
  Folio.Guest := Guest;
  Folio.Company := Company;
  Folio.Guests := Guests;
  Folio.Arrival := Today;
  Folio.Departure := Today + Nights;
  Folio.LastNight := Today - 1;
  Folio.Locator := LocatorOf(Room, Today, Sequence);
  Folios.Add(Folio);
  Folios.Sort(CompareFolios);
  Result := Folio.Locator;
end;

function KeyCard(Room: Integer): string;
var
  Folio: TFolio;
begin
  Folio := FolioOf(Room);
  Result := EncodeCard(Key, Room, Folio.Arrival, Folio.Departure, Folio.Guest);
end;

function KeyOpens(const Card: string; Room: Integer; const Day: string): Boolean;
begin
  Result := CardOpens(Key, Card, Room, ParseDay(Day));
end;

function ValidLocator(const Locator: string): Boolean;
begin
  Result := LocatorIsValid(Locator);
end;

procedure Post(Folio: TFolio; Day: Integer; Kind: TChargeKind; const Text: string;
  Amount: Currency);
var
  Charge: TCharge;
begin
  Folio.Add(Day, Kind, Text, Amount);
  Charge := TCharge.Create;
  try
    Charge.Day := Day;
    Charge.Kind := Kind;
    Charge.Text := Text;
    Charge.Amount := Amount;
    if Kind = ckPayment then
      Charge.Amount := -Amount;
    Journal.Append(Folio.Room, Charge);
  finally
    Charge.Free;
  end;
  Journal.Save;
end;

procedure AddCharge(Room: Integer; const Kind, Text: string; Amount: Currency);
var
  K: TChargeKind;
begin
  NeedOpen;
  for K := ckPhone to ckTax do
    if SameText(ChargeNames[K], Kind) then
    begin
      Post(FolioOf(Room), Today, K, Text, Amount);
      Exit;
    end;
  raise EHotelError.CreateFmt('Unknown charge: %s', [Kind]);
end;

procedure Pay(Room: Integer; const Text: string; Amount: Currency);
begin
  NeedOpen;
  Post(FolioOf(Room), Today, ckPayment, Text, Amount);
end;

function ImportCalls(const FileName: string): Integer;
var
  Calls: TPhoneCalls;
  Room: TRoom;
  Folio: TFolio;
  I: Integer;
begin
  NeedOpen;
  Result := 0;
  Calls := ReadCalls(FileName);
  for I := 0 to High(Calls) do
  begin
    Room := Rooms.OfExtension(Calls[I].Extension);
    if Room = nil then
      Continue;
    Folio := FindFolio(Room.Number);
    if Folio = nil then
      Continue;
    Post(Folio, Calls[I].Day, ckPhone, Format('Call to %s, %d s', [Calls[I].Number,
      Calls[I].Seconds]), CallPrice(Calls[I]));
    Inc(Result);
  end;
end;

function BalanceOf(Room: Integer): Currency;
begin
  Result := FolioOf(Room).Balance;
end;

procedure CloseDay;
var
  I: Integer;
  Folio: TFolio;
begin
  NeedOpen;
  for I := 0 to Folios.Count - 1 do
  begin
    Folio := TFolio(Folios[I]);
    if (Folio.LastNight >= Today) or (Folio.Departure <= Today) then
      Continue;
    Post(Folio, Today, ckRoom, 'Room ' + Rooms.Get(Folio.Room).Category,
      Rates.RateOf(Rooms.Get(Folio.Room).Category, Today, Folio.Guests));
    Post(Folio, Today, ckTax, 'City tax', CityTax * Folio.Guests);
    Folio.LastNight := Today;
  end;
  Inc(Today);
end;

function BillText(Room: Integer): string;
var
  Stream: TMemoryStream;
  Lines: TStringList;
begin
  Stream := TMemoryStream.Create;
  Lines := TStringList.Create;
  try
    PrintBill(Stream, HotelName, FolioOf(Room));
    Stream.Position := 0;
    Lines.LoadFromStream(Stream);
    Result := Lines.Text;
  finally
    Lines.Free;
    Stream.Free;
  end;
end;

procedure SaveBill(Room: Integer; const FileName: string);
var
  Stream: TFileStream;
  Folio: TFolio;
begin
  Folio := FolioOf(Room);
  Stream := TFileStream.Create(FileName, fmCreate);
  try
    PrintBill(Stream, HotelName, Folio);
  finally
    Stream.Free;
  end;
end;

procedure SaveHouseList(const FileName: string);
var
  Stream: TFileStream;
begin
  NeedOpen;
  Stream := TFileStream.Create(FileName, fmCreate);
  try
    PrintHouse(Stream, HotelName, Folios, Today);
  finally
    Stream.Free;
  end;
end;

procedure CheckOut(Room: Integer);
var
  Folio: TFolio;
begin
  Folio := FolioOf(Room);
  if Folio.Balance <> 0 then
    raise EHotelError.CreateFmt('Room %d has to pay %s', [Room, MoneyText(Folio.Balance)]);
  Folios.Remove(Folio);
  Folio.Free;
end;

function JournalTotal(const Day: string): Currency;
begin
  NeedOpen;
  Result := Journal.DayTotal(ParseDay(Day));
end;

function ExportJournal(const Day: string): Integer;
begin
  NeedOpen;
  Result := Journal.MarkExported(ParseDay(Day));
  Journal.Save;
end;

initialization
  Folios := TList.Create;

finalization
  CloseHotel;
  Folios.Free;

end.
