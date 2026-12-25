unit HtRooms;

interface

uses Classes;

type
  TRoom = class
  public
    Number: Integer;
    Category: string;
    Beds: Integer;
    Extension: Integer;
  end;

  TRoomList = class
  private
    FRooms: TList;
    function GetCount: Integer;
    function GetRoom(Index: Integer): TRoom;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function Get(Number: Integer): TRoom;
    function OfExtension(Extension: Integer): TRoom;
    property Count: Integer read GetCount;
    property Rooms[Index: Integer]: TRoom read GetRoom; default;
  end;

implementation

uses SysUtils, HtTypes, HtText;

constructor TRoomList.Create;
begin
  inherited Create;
  FRooms := TList.Create;
end;

destructor TRoomList.Destroy;
var
  I: Integer;
begin
  for I := 0 to FRooms.Count - 1 do
    Rooms[I].Free;
  FRooms.Free;
  inherited Destroy;
end;

function TRoomList.GetCount: Integer;
begin
  Result := FRooms.Count;
end;

function TRoomList.GetRoom(Index: Integer): TRoom;
begin
  Result := TRoom(FRooms[Index]);
end;

procedure TRoomList.LoadFromFile(const FileName: string);
var
  F: TextFile;
  Line: string;
  Room: TRoom;
begin
  AssignFile(F, FileName);
  Reset(F);
  try
    while not Eof(F) do
    begin
      Readln(F, Line);
      if (Trim(Line) = '') or (Line[1] = ';') then
        Continue;
      Room := TRoom.Create;
      FRooms.Add(Room);
      Room.Number := StrToInt(CutField(Line, ','));
      Room.Category := CutField(Line, ',');
      Room.Beds := StrToIntDef(CutField(Line, ','), 2);
      Room.Extension := StrToIntDef(CutField(Line, ','), Room.Number);
    end;
  finally
    CloseFile(F);
  end;
end;

function TRoomList.Get(Number: Integer): TRoom;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if Rooms[I].Number = Number then
    begin
      Result := Rooms[I];
      Exit;
    end;
  raise EHotelError.CreateFmt('There is no room %d', [Number]);
end;

function TRoomList.OfExtension(Extension: Integer): TRoom;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Count - 1 do
    if Rooms[I].Extension = Extension then
      Result := Rooms[I];
end;

end.
