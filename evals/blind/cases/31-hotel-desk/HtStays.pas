unit HtStays;

interface

uses Classes, HtTypes, HtRooms, HtGuests, HtFolio;

type
  TStay = class
  private
    FId: Integer;
    FRoom: TRoom;
    FGuest: TGuest;
    FArrival: TDateTime;
    FDeparture: TDateTime;
    FAdults: Integer;
    FState: TStayState;
    FFolio: TFolio;
  public
    constructor Create(AId: Integer; ARoom: TRoom; AGuest: TGuest; AArrival, ADeparture: TDateTime;
      AAdults: Integer);
    destructor Destroy; override;
    function Nights: Integer;
    function Overlaps(First, Last: TDateTime): Boolean;
    procedure CheckIn;
    procedure CheckOut;
    procedure Cancel;
    property Id: Integer read FId;
    property Room: TRoom read FRoom;
    property Guest: TGuest read FGuest;
    property Arrival: TDateTime read FArrival;
    property Departure: TDateTime read FDeparture;
    property Adults: Integer read FAdults;
    property State: TStayState read FState;
    property Folio: TFolio read FFolio;
  end;

  TStayBook = class
  private
    FStays: TList;
    FLastId: Integer;
    function GetCount: Integer;
    function GetStay(Index: Integer): TStay;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function IsFree(Room: TRoom; Arrival, Departure: TDateTime): Boolean;
    function Book(Room: TRoom; Guest: TGuest; Arrival, Departure: TDateTime;
      Adults: Integer): TStay;
    function Find(Id: Integer): TStay;
    function InRoom(Room: TRoom; Moment: TDateTime): TStay;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TStay read GetStay; default;
  end;

implementation

uses SysUtils, HtLocale;

constructor TStay.Create(AId: Integer; ARoom: TRoom; AGuest: TGuest; AArrival,
  ADeparture: TDateTime; AAdults: Integer);
begin
  inherited Create;
  FFolio := TFolio.Create;
  FId := AId;
  FRoom := ARoom;
  FGuest := AGuest;
  FArrival := Trunc(AArrival);
  FDeparture := Trunc(ADeparture);
  FAdults := AAdults;
end;

destructor TStay.Destroy;
begin
  FFolio.Free;
  FGuest.Free;
  inherited Destroy;
end;

function TStay.Nights: Integer;
begin
  Result := Trunc(FDeparture) - Trunc(FArrival);
end;

{ The day of departure is free for the next guest. }
function TStay.Overlaps(First, Last: TDateTime): Boolean;
begin
  Result := (FState in [ssBooked, ssInHouse]) and (First < FDeparture) and (Last > FArrival);
end;

procedure TStay.CheckIn;
begin
  if FState <> ssBooked then
    raise EHotelError.CreateFmt('Stay %d cannot check in', [FId]);
  if FRoom.Occupied or (FRoom.State <> rsClean) then
    raise EHotelError.CreateFmt('Room %d is not ready', [FRoom.Number]);
  FState := ssInHouse;
  FRoom.GuestName := FGuest.ShortName;
end;

procedure TStay.CheckOut;
begin
  if FState <> ssInHouse then
    raise EHotelError.CreateFmt('Stay %d is not in the house', [FId]);
  if FFolio.Balance <> 0 then
    raise EHotelError.CreateFmt('Stay %d still has to pay %s', [FId, MoneyText(FFolio.Balance)]);
  FState := ssLeft;
  FRoom.GuestName := '';
  FRoom.State := rsDirty;
end;

procedure TStay.Cancel;
begin
  if FState <> ssBooked then
    raise EHotelError.CreateFmt('Stay %d cannot be cancelled', [FId]);
  FState := ssCancelled;
end;

constructor TStayBook.Create;
begin
  inherited Create;
  FStays := TList.Create;
end;

destructor TStayBook.Destroy;
begin
  Clear;
  FStays.Free;
  inherited Destroy;
end;

procedure TStayBook.Clear;
var
  I: Integer;
begin
  for I := 0 to FStays.Count - 1 do
    TStay(FStays[I]).Free;
  FStays.Clear;
  FLastId := 0;
end;

function TStayBook.GetCount: Integer;
begin
  Result := FStays.Count;
end;

function TStayBook.GetStay(Index: Integer): TStay;
begin
  Result := TStay(FStays[Index]);
end;

function TStayBook.IsFree(Room: TRoom; Arrival, Departure: TDateTime): Boolean;
var
  I: Integer;
begin
  Result := Room.State <> rsBlocked;
  for I := 0 to Count - 1 do
    if (Items[I].Room = Room) and Items[I].Overlaps(Arrival, Departure) then
      Result := False;
end;

function TStayBook.Book(Room: TRoom; Guest: TGuest; Arrival, Departure: TDateTime;
  Adults: Integer): TStay;
begin
  if Departure <= Arrival then
    raise EHotelError.Create('The stay needs one night at least');
  if (Adults < 1) or (Adults > Room.Beds) then
    raise EHotelError.CreateFmt('Room %d has %d beds', [Room.Number, Room.Beds]);
  if not IsFree(Room, Arrival, Departure) then
    raise EHotelError.CreateFmt('Room %d is taken from %s to %s', [Room.Number, DayText(Arrival),
      DayText(Departure)]);
  Inc(FLastId);
  Result := TStay.Create(FLastId, Room, Guest, Arrival, Departure, Adults);
  FStays.Add(Result);
end;

function TStayBook.Find(Id: Integer): TStay;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    Result := Items[I];
    if Result.Id = Id then
      Exit;
  end;
  raise EHotelError.CreateFmt('There is no stay %d', [Id]);
end;

function TStayBook.InRoom(Room: TRoom; Moment: TDateTime): TStay;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Count - 1 do
    if (Items[I].Room = Room) and (Items[I].State = ssInHouse) and (Moment >= Items[I].Arrival) and
      (Moment < Items[I].Departure + 1) then
      Result := Items[I];
end;

end.
