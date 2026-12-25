unit HtRooms;

interface

uses Classes, HtTypes;

type
  TRoom = class
  private
    FNumber: Integer;
    FCategory: string;
    FBeds: Integer;
    FExtension: Integer;
    FState: TRoomState;
    FGuestName: string;
  public
    property Number: Integer read FNumber;
    property Category: string read FCategory;
    property Beds: Integer read FBeds;
    property Extension: Integer read FExtension;
    property State: TRoomState read FState write FState;
    property GuestName: string read FGuestName write FGuestName;
    function Floor: Integer;
    function Occupied: Boolean;
  end;

  TRoomList = class
  private
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TRoom;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure LoadFromFile(const FileName: string);
    function Find(Number: Integer): TRoom;
    function ByExtension(Extension: Integer): TRoom;
    function CountOf(const Category: string): Integer;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TRoom read GetItem; default;
  end;

implementation

uses SysUtils, HtText;

function TRoom.Floor: Integer;
begin
  Result := FNumber div 100;
end;

function TRoom.Occupied: Boolean;
begin
  Result := FGuestName <> '';
end;

constructor TRoomList.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TRoomList.Destroy;
begin
  Clear;
  FItems.Free;
  inherited Destroy;
end;

procedure TRoomList.Clear;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TRoom(FItems[I]).Free;
  FItems.Clear;
end;

function TRoomList.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TRoomList.GetItem(Index: Integer): TRoom;
begin
  Result := TRoom(FItems[Index]);
end;

function CompareRooms(Item1, Item2: Pointer): Integer;
begin
  Result := TRoom(Item1).Number - TRoom(Item2).Number;
end;

{ number;category;beds;extension }
procedure TRoomList.LoadFromFile(const FileName: string);
var
  Lines: TStringList;
  Line: string;
  Room: TRoom;
  I: Integer;
begin
  Clear;
  Lines := TStringList.Create;
  try
    LoadTable(FileName, Lines);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      Room := TRoom.Create;
      FItems.Add(Room);
      Room.FNumber := StrToInt(NextField(Line, ';'));
      Room.FCategory := UpperCase(NextField(Line, ';'));
      Room.FBeds := StrToIntDef(NextField(Line, ';'), 2);
      Room.FExtension := StrToIntDef(NextField(Line, ';'), Room.FNumber);
    end;
  finally
    Lines.Free;
  end;
  FItems.Sort(CompareRooms);
  for I := 1 to Count - 1 do
    if Items[I].Number = Items[I - 1].Number then
      raise EHotelError.CreateFmt('Room %d is twice in the list', [Items[I].Number]);
end;

function TRoomList.Find(Number: Integer): TRoom;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    Result := Items[I];
    if Result.Number = Number then
      Exit;
  end;
  raise EHotelError.CreateFmt('There is no room %d', [Number]);
end;

function TRoomList.ByExtension(Extension: Integer): TRoom;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Count - 1 do
    if Items[I].Extension = Extension then
      Result := Items[I];
end;

function TRoomList.CountOf(const Category: string): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    if (Items[I].Category = Category) and (Items[I].State <> rsBlocked) then
      Inc(Result);
end;

end.
