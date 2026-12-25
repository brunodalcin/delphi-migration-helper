unit HtBoard;

interface

uses Classes, HtRooms;

type
  { The plan of the house on the wall screen: one tile for each room }
  TRoomBoard = class(TComponent)
  private
    procedure AddTile(Room: TRoom);
    function TileAt(Floor, Place: Integer): TComponent;
    function RoomOf(Tile: TComponent): TRoom;
  public
    procedure Build(Rooms: TRoomList);
    procedure Draw(Lines: TStrings);
    function FreeRooms: Integer;
  end;

implementation

uses SysUtils, HtTypes, HtText;

const
  TileWidth = 18;

procedure TRoomBoard.AddTile(Room: TRoom);
var
  Tile: TComponent;
begin
  Tile := TComponent.Create(Self);
  Tile.Name := Format('Tile%d_%d', [Room.Floor, Room.Number mod 100]);
  Tile.Tag := NativeInt(Room);
end;

function TRoomBoard.RoomOf(Tile: TComponent): TRoom;
begin
  Result := TRoom(Tile.Tag);
end;

procedure TRoomBoard.Build(Rooms: TRoomList);
var
  I: Integer;
begin
  DestroyComponents;
  for I := 0 to Rooms.Count - 1 do
    AddTile(Rooms[I]);
end;

function TRoomBoard.TileAt(Floor, Place: Integer): TComponent;
begin
  Result := FindComponent(Format('Tile%d_%d', [Floor, Place]));
end;

{ The top floor comes first, as on the plan. }
procedure TRoomBoard.Draw(Lines: TStrings);
var
  Floor, Place, Top, Last, I: Integer;
  Room: TRoom;
  Line, Cell: string;
begin
  Top := 0;
  Last := 0;
  for I := 0 to ComponentCount - 1 do
  begin
    Room := RoomOf(Components[I]);
    if Room.Floor > Top then
      Top := Room.Floor;
    if Room.Number mod 100 > Last then
      Last := Room.Number mod 100;
  end;
  for Floor := Top downto 1 do
  begin
    Line := '';
    for Place := 1 to Last do
    begin
      Cell := '';
      if TileAt(Floor, Place) <> nil then
      begin
        Room := RoomOf(TileAt(Floor, Place));
        Cell := IntToStr(Room.Number) + StateLetters[Room.State] + ' ' + Room.GuestName;
      end;
      Line := Line + '|' + PadRight(Cell, TileWidth);
    end;
    Lines.Add(Line + '|');
  end;
end;

function TRoomBoard.FreeRooms: Integer;
var
  I: Integer;
  Room: TRoom;
begin
  Result := 0;
  for I := 0 to ComponentCount - 1 do
  begin
    Room := RoomOf(Components[I]);
    if not Room.Occupied and (Room.State = rsClean) then
      Inc(Result);
  end;
end;

end.
