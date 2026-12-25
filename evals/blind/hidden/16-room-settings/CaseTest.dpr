program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, RoomSettings;
const
  NewFile = '5B3130315D0D0A4578747261733D5B657842616C636F6E792C6578536166655D0D0A466C6F6F723D' +
    '310D0A4B696E643D726B446F75626C650D0A526174653D3138392E39300D0A52656D61726B3D7669' +
    '73746120962070E174696F0D0A536D6F6B696E673D736D466F7262696464656E0D0A5469746C653D' +
    '4A617264696D204970EA0D0A57696E673D420D0A5B3230355D0D0A4578747261733D5B5D0D0A466C' +
    '6F6F723D320D0A4B696E643D726B53696E676C650D0A526174653D302E30300D0A536D6F6B696E67' +
    '3D736D416C6C6F7765640D0A57696E673D410D0A';
  OldFile = '5B3331305D0D0A4578747261733D5B65784B69746368656E5D0D0A466C6F6F723D330D0A4B696E64' +
    '3D726B53756974650D0A526174653D3435352E35300D0A52656D61726B3D613D620D0A536D6F6B69' +
    '6E673D736D466F7262696464656E0D0A5469746C653D5375ED746520496D70657269616C0D0A5769' +
    '6E673D430D0A5B375D0D0A4578747261733D5B5D0D0A466C6F6F723D300D0A4B696E643D726B4661' +
    '6D696C790D0A526174653D38302E30300D0A536D6F6B696E673D736D466F7262696464656E0D0A57' +
    '696E673DC70D0A';
var
  Panel, Other: Pointer;
begin
  AddRoom(101);
  AddRoom(205);
  SetRoomText(101, 'Title', 'Jardim Ip' + Txt([$EA]));
  SetRoomText(101, 'Wing', 'B');
  SetRoomText(101, 'Kind', 'rkDouble');
  SetRoomText(101, 'Extras', '[exBalcony,exSafe]');
  SetRoomText(101, 'Rate', '189.90');
  SetRoomText(101, 'Remark', 'vista ' + Txt([$2013]) + ' p' + Txt([$E1]) + 'tio');
  SetRoomText(205, 'Smoking', 'smAllowed');
  Check(RoomText(101, 'Title') = 'Jardim Ip' + Txt([$EA]), 'title');
  Check(RoomText(101, 'Wing') = 'B', 'wing');
  Check(RoomText(101, 'Extras') = '[exBalcony,exSafe]', 'extras');
  Check(RoomText(205, 'Wing') = 'A', 'first wing');
  Check(RoomText(205, 'Floor') = '2', 'floor from the number');
  Check(RoomText(205, 'Title') = '', 'empty title');
  SaveRooms('new.txt');
  Check(ReadHex('new.txt') = NewFile, 'bytes of the room file');
  WriteHex('old.txt', OldFile);
  LoadRooms('old.txt');
  Check(RoomCount = 2, 'rooms of the old version');
  Check(RoomText(310, 'Title') = 'Su' + Txt([$ED]) + 'te Imperial', 'title of the old version');
  Check(RoomText(310, 'Remark') = 'a=b', 'remark of the old version');
  Check(RoomText(310, 'Rate') = '455.50', 'rate of the old version');
  Check(RoomText(7, 'Wing') = Txt([$C7]), 'wing of the old version');
  SaveRooms('old2.txt');
  Check(ReadHex('old2.txt') = OldFile, 'old file written again');
  AddRoom(412);
  CopyRoom(310, 412);
  Check(RoomText(412, 'Title') = 'Su' + Txt([$ED]) + 'te Imperial', 'copied title');
  Check(RoomText(412, 'Wing') = 'C', 'copied wing');
  Check(RoomText(412, 'Extras') = '[exKitchen]', 'copied extras');
  Check(RoomText(412, 'Floor') = '4', 'floor is not copied');
  Panel := FakePointer;
  Other := @Panel;
  ShowOnPanel(310, Panel);
  ShowOnPanel(7, Other);
  Check(PanelOfRoom(310) = Panel, 'panel of a room');
  Check(PanelOfRoom(7) = Other, 'panel of another room');
  Check(PanelOfRoom(412) = nil, 'room without a panel');
  Check(RoomOnPanel(Panel) = 310, 'room on a panel');
  ClearRooms;
  Check(PanelOfRoom(310) = nil, 'no panel after clearing');
  Check(RoomCount = 0, 'no rooms left');
  Writeln('PASS');
end.
