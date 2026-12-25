unit HotelDesk;

interface

procedure OpenHotel(const Name, PoliceCode, RoomFile, RateFile: string);
procedure CloseHotel;
function QuoteStay(const Category, Arrival, Departure: string): Currency;
function BookStay(RoomNumber: Integer; const Guest, Country, Passport, Birth, Arrival,
  Departure: string; Adults: Integer): Integer;
procedure CheckInStay(StayId: Integer);
procedure CheckOutStay(StayId: Integer);
procedure CancelStay(StayId: Integer);
procedure AddService(StayId: Integer; const Day, Text: string; Amount: Currency);
procedure AddMinibar(StayId: Integer; const Day: string; Amount: Currency);
procedure PayStay(StayId: Integer; const Day: string; Amount: Currency);
function StayBalance(StayId: Integer): Currency;
function StayTax(StayId: Integer): Currency;
function RunNight(const Night: string): Currency;
function PostCalls(const FileName: string): Integer;
function BillText(StayId: Integer): string;
function BoardText: string;
function FreeRoomCount: Integer;
function IncomeText(const First, Last: string): string;
function DoorCard(StayId, Copies: Integer): string;
procedure SaveRegistration(const FileName, Day: string);

implementation

uses SysUtils, Classes, HtTypes, HtLocale, HtText, HtRooms, HtRates, HtGuests, HtStays, HtFolio,
  HtPhone, HtKeys, HtBoard, HtPolice, HtAudit;

const
  CheckInHour = 14 / 24;
  CheckOutHour = 11 / 24;

var
  HotelName: string;
  HotelCode: string;
  Rooms: TRoomList;
  Rates: TRateTable;
  Stays: TStayBook;
  Board: TRoomBoard;

procedure NeedOpen;
begin
  if Rooms = nil then
    raise EHotelError.Create('The hotel is not open');
end;

procedure CloseHotel;
begin
  FreeAndNil(Board);
  FreeAndNil(Stays);
  FreeAndNil(Rates);
  FreeAndNil(Rooms);
end;

procedure OpenHotel(const Name, PoliceCode, RoomFile, RateFile: string);
begin
  CloseHotel;
  HotelName := Name;
  HotelCode := PoliceCode;
  Rooms := TRoomList.Create;
  Rates := TRateTable.Create;
  Stays := TStayBook.Create;
  Board := TRoomBoard.Create(nil);
  Rooms.LoadFromFile(RoomFile);
  Rates.LoadFromFile(RateFile);
  Board.Build(Rooms);
end;

function QuoteStay(const Category, Arrival, Departure: string): Currency;
begin
  NeedOpen;
  if Rooms.CountOf(UpperCase(Category)) = 0 then
    raise EHotelError.CreateFmt('There are no rooms of category %s', [Category]);
  Result := Rates.StayPrice(UpperCase(Category), ParseDay(Arrival), ParseDay(Departure));
end;

function BookStay(RoomNumber: Integer; const Guest, Country, Passport, Birth, Arrival,
  Departure: string; Adults: Integer): Integer;
var
  Person: TGuest;
begin
  NeedOpen;
  Person := TGuest.Create(Guest, Country, Passport, ParseDay(Birth));
  try
    if Person.AgeOn(ParseDay(Arrival)) < 18 then
      raise EHotelError.Create('The first guest has to be of age');
    Result := Stays.Book(Rooms.Find(RoomNumber), Person, ParseDay(Arrival), ParseDay(Departure),
      Adults).Id;
  except
    Person.Free;
    raise;
  end;
end;

procedure CheckInStay(StayId: Integer);
begin
  NeedOpen;
  Stays.Find(StayId).CheckIn;
end;

procedure CheckOutStay(StayId: Integer);
begin
  NeedOpen;
  Stays.Find(StayId).CheckOut;
end;

procedure CancelStay(StayId: Integer);
begin
  NeedOpen;
  Stays.Find(StayId).Cancel;
end;

procedure AddService(StayId: Integer; const Day, Text: string; Amount: Currency);
begin
  NeedOpen;
  Stays.Find(StayId).Folio.Add(ParseDay(Day), ckService, Text, Amount);
end;

procedure AddMinibar(StayId: Integer; const Day: string; Amount: Currency);
begin
  NeedOpen;
  Stays.Find(StayId).Folio.Add(ParseDay(Day), ckMinibar, ChargeNames[ckMinibar], Amount);
end;

procedure PayStay(StayId: Integer; const Day: string; Amount: Currency);
begin
  NeedOpen;
  Stays.Find(StayId).Folio.Add(ParseDay(Day), ckPayment, ChargeNames[ckPayment], Amount);
end;

function StayBalance(StayId: Integer): Currency;
begin
  NeedOpen;
  Result := Stays.Find(StayId).Folio.Balance;
end;

function StayTax(StayId: Integer): Currency;
var
  Stay: TStay;
begin
  NeedOpen;
  Stay := Stays.Find(StayId);
  Result := Stay.Folio.TouristTax(Stay.Nights, Stay.Adults);
end;

function RunNight(const Night: string): Currency;
begin
  NeedOpen;
  Result := PostNight(Stays, Rates, ParseDay(Night));
end;

{ Returns the number of calls that were put on a bill. }
function PostCalls(const FileName: string): Integer;
var
  Calls: TPhoneCalls;
  Room: TRoom;
  Stay: TStay;
  Price: Currency;
  I: Integer;
begin
  NeedOpen;
  Result := 0;
  Calls := ReadCalls(FileName);
  for I := 0 to High(Calls) do
  begin
    Price := CallPrice(Calls[I]);
    Room := Rooms.ByExtension(Calls[I].Extension);
    if (Price = 0) or (Room = nil) then
      Continue;
    Stay := Stays.InRoom(Room, Calls[I].Start);
    if Stay = nil then
      Continue;
    Stay.Folio.Add(Calls[I].Start, ckPhone, 'Call ' + ClockText(Calls[I].Start) + ' ' +
      Calls[I].Number, Price);
    Inc(Result);
  end;
end;

function BillText(StayId: Integer): string;
var
  Stay: TStay;
  Lines: TStringList;
begin
  NeedOpen;
  Stay := Stays.Find(StayId);
  Lines := TStringList.Create;
  try
    Lines.Add(HotelName);
    Stay.Folio.Print(Lines, Format('%s, room %d, %s to %s', [Stay.Guest.Name, Stay.Room.Number,
      DayText(Stay.Arrival), DayText(Stay.Departure)]));
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

function BoardText: string;
var
  Lines: TStringList;
begin
  NeedOpen;
  Lines := TStringList.Create;
  try
    Board.Draw(Lines);
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

function FreeRoomCount: Integer;
begin
  NeedOpen;
  Result := Board.FreeRooms;
end;

function IncomeText(const First, Last: string): string;
var
  Lines: TStringList;
begin
  NeedOpen;
  Lines := TStringList.Create;
  try
    IncomeReport(Stays, ParseDay(First), ParseDay(Last), Lines);
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

function DoorCard(StayId, Copies: Integer): string;
var
  Stay: TStay;
begin
  NeedOpen;
  Stay := Stays.Find(StayId);
  Result := CardCommand(Stay.Room.Number, Stay.Arrival + CheckInHour,
    Stay.Departure + CheckOutHour, Copies);
end;

procedure SaveRegistration(const FileName, Day: string);
begin
  NeedOpen;
  WriteRegistration(FileName, HotelCode, ParseDay(Day), Stays);
end;

initialization

finalization
  CloseHotel;

end.
