unit RoomSettings;

interface

procedure ClearRooms;
procedure AddRoom(Number: Integer);
function RoomCount: Integer;
procedure SetRoomText(Number: Integer; const Setting, Text: string);
function RoomText(Number: Integer; const Setting: string): string;
procedure CopyRoom(FromNumber, ToNumber: Integer);
procedure SaveRooms(const FileName: string);
procedure LoadRooms(const FileName: string);
procedure ShowOnPanel(Number: Integer; Panel: Pointer);
function PanelOfRoom(Number: Integer): Pointer;
function RoomOnPanel(Panel: Pointer): Integer;

implementation

uses Classes, RoomTypes, RoomFile, PropText, PanelLinks;

var
  Rooms: TList;
  Links: TPanelLinks;

procedure ClearRooms;
var
  I: Integer;
begin
  for I := 0 to Rooms.Count - 1 do
  begin
    Links.Detach(TRoom(Rooms[I]).Number);
    TRoom(Rooms[I]).Free;
  end;
  Rooms.Clear;
end;

function FindRoom(Number: Integer): TRoom;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Rooms.Count - 1 do
    if TRoom(Rooms[I]).Number = Number then
      Result := TRoom(Rooms[I]);
  if Result = nil then
    raise ERoomError.CreateFmt('Room %d not found', [Number]);
end;

procedure AddRoom(Number: Integer);
begin
  Rooms.Add(TRoom.Create(Number));
end;

function RoomCount: Integer;
begin
  Result := Rooms.Count;
end;

procedure SetRoomText(Number: Integer; const Setting, Text: string);
begin
  TextToProp(FindRoom(Number), Setting, Text);
end;

function RoomText(Number: Integer; const Setting: string): string;
begin
  Result := PropToText(FindRoom(Number), Setting);
end;

procedure CopyRoom(FromNumber, ToNumber: Integer);
var
  Names: TStringList;
  I: Integer;
begin
  Names := TStringList.Create;
  try
    ListProps(FindRoom(FromNumber), Names);
    for I := 0 to Names.Count - 1 do
      if Names[I] <> 'Floor' then
        SetRoomText(ToNumber, Names[I], RoomText(FromNumber, Names[I]));
  finally
    Names.Free;
  end;
end;

procedure SaveRooms(const FileName: string);
begin
  SaveRoomList(FileName, Rooms);
end;

procedure LoadRooms(const FileName: string);
begin
  ClearRooms;
  LoadRoomList(FileName, Rooms);
end;

procedure ShowOnPanel(Number: Integer; Panel: Pointer);
begin
  Links.Attach(FindRoom(Number).Number, Panel);
end;

function PanelOfRoom(Number: Integer): Pointer;
begin
  Result := Links.PanelOf(Number);
end;

function RoomOnPanel(Panel: Pointer): Integer;
begin
  Result := Links.RoomOf(Panel);
end;

initialization
  Rooms := TList.Create;
  Links := TPanelLinks.Create;

finalization
  ClearRooms;
  Links.Free;
  Rooms.Free;

end.
