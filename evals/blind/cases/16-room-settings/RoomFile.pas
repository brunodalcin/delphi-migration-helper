unit RoomFile;

interface

uses Classes;

procedure SaveRoomList(const FileName: string; Rooms: TList);
procedure LoadRoomList(const FileName: string; Rooms: TList);

implementation

uses SysUtils, RoomTypes, PropText;

procedure SaveRoomList(const FileName: string; Rooms: TList);
var
  Lines, Names: TStringList;
  Room: TRoom;
  Text: string;
  I, J: Integer;
begin
  Lines := TStringList.Create;
  Names := TStringList.Create;
  try
    for I := 0 to Rooms.Count - 1 do
    begin
      Room := TRoom(Rooms[I]);
      Lines.Add(Format('[%d]', [Room.Number]));
      ListProps(Room, Names);
      Names.Sort;
      for J := 0 to Names.Count - 1 do
      begin
        Text := PropToText(Room, Names[J]);
        if Text <> '' then
          Lines.Add(Names[J] + '=' + Text);
      end;
    end;
    Lines.SaveToFile(FileName);
  finally
    Names.Free;
    Lines.Free;
  end;
end;

procedure LoadRoomList(const FileName: string; Rooms: TList);
var
  Lines: TStringList;
  Room: TRoom;
  Line: string;
  I: Integer;
begin
  Room := nil;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      if Line = '' then
        Continue;
      if Line[1] = '[' then
      begin
        Room := TRoom.Create(StrToInt(Copy(Line, 2, Pos(']', Line) - 2)));
        Rooms.Add(Room);
      end
      else if Room = nil then
        raise ERoomError.Create('Room file without a room number')
      else
        TextToProp(Room, Copy(Line, 1, Pos('=', Line) - 1), Copy(Line, Pos('=', Line) + 1, MaxInt));
    end;
  finally
    Lines.Free;
  end;
end;

end.
