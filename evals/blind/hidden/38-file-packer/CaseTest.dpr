program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, FilePacker;

const
  SongHex = '566572736520313A20726F772C20726F772C20726F7720796F757220626F61740D0A566572736520323A2072' +
    '6F772C20726F772C20726F7720796F757220626F61740D0A566572736520333A20726F772C20726F772C2072' +
    '6F7720796F757220626F61740D0A566572736520343A20726F772C20726F772C20726F7720796F757220626F' +
    '61740D0A566572736520353A20726F772C20726F772C20726F7720796F757220626F61740D0A566572736520' +
    '363A20726F772C20726F772C20726F7720796F757220626F61740D0A';
  PlainHex = '50414B3100566572736520313A2020726F772C04062079006F757220626F6174B40D0A210332210F210C3321' +
    '0F6D210C34210F210C35210F210C3603210F2106042D2200000065B20000006E62000000801E000000FC3C00' +
    '0000DBF4BBBA95BFFC15F36BFB63A14F733BAD6D74E2DB3C4F44B732A05944BE881653B7A5CEF6FA74C64F2D' +
    '87AB89A070F5D22C74DB4AB51EF87F39935850B93268CBDAA86D8C5507114B57FE6F1F76F76C94CFDB9537B8' +
    '8C71BEC0780323FCFF171FAB8669430048692080027A000154657874732F536F6E672E747874000000000000' +
    '00000000000000000000000000000000000000000000000000000000000000000100CC0000003C000000ADAA' +
    'A7E604000000C57369366E6F7465732F4DFC6E7A6520802E7478740000000000000000000000000000000000' +
    '0000000000000000000000000000000000000200900100008000000095BE670A40000000C573693674696E79' +
    '0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000' +
    '0000000000000400000004000000E3F8DE40C0000000C57369366E6F7468696E670000000000000000000000' +
    '0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000' +
    '00000000C4000000C573693673616D6500000000000000000000000000000000000000000000000000000000' +
    '00000000000000000000000000000000000000000100050000000400000053ABA44DC4000000C5736936C800' +
    '00000500000050454E44';
  SealedHex = '50414B315600B498EB3BBA10E0FE13ECF59652846D9991994FCF3BA33D3C4A82CC475BA850E0D7C714AB5EC2' +
    'C445F57AD00CCC32027DC79C2E56DD8270F8141480A7F1C89C188F998FFDCC193CBC736F6E67000000000000' +
    '0000000000000000000000000000000000000000000000000000000000000000000000000000000000000101' +
    'CC0000003C000000ADAAA7E604000000C5736936736563726574000000000000000000000000000000000000' +
    '0000000000000000000000000000000000000000000000000000000000010E0000000E000000E97060A04000' +
    '0000C57369364E0000000200000050454E44';
  OldHex = '50414B31819DB7336A880F96E771CFB2AB87740E62E472000000000000000000000000000000000000000000' +
    '0000000000000000000000000000000000000000000000000000000001011100000009000000F835C2680400' +
    '0000C57369367A7A000000000000000000000000000000000000000000000000000000000000000000000000' +
    '000000000000000000000000000001011A00000007000000026BBC710D000000C57369361400000002000000' +
    '50454E44';

procedure CheckHex(const FileName, Expected, What: string);
var
  Got: string;
  I: Integer;
begin
  Got := ReadHex(FileName);
  for I := 1 to Length(Got) div 2 do
    if I * 2 <= Length(Expected) then
      Check(Copy(Got, I * 2 - 1, 2) = Copy(Expected, I * 2 - 1, 2), What + ': byte ' + IntToStr(I - 1));
  Check(Length(Got) = Length(Expected), What + ': size');
end;

function Row(const Name, Size, Packed_, Method: string): string;
begin
  Result := Name + StringOfChar(' ', 32 - Length(Name) - Length(Size)) + Size +
    StringOfChar(' ', 8 - Length(Packed_)) + Packed_ + '  ' + Method +
    StringOfChar(' ', 6 - Length(Method));
end;

function Song: string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to 6 do
    Result := Result + 'Verse ' + IntToStr(I) + ': row, row, row your boat'#13#10;
end;

function Mixed: string;
var
  I, Value: Integer;
begin
  Result := '';
  Value := 7;
  for I := 1 to 400 do
  begin
    Value := (Value * 109 + 89) mod 1024;
    if Value < 460 then
      Result := Result + 'e'
    else if Value < 700 then
      Result := Result + 'n'
    else if Value < 860 then
      Result := Result + Txt([$FC])
    else if Value < 960 then
      Result := Result + '-'
    else
      Result := Result + Txt([$20AC]);
  end;
end;

var
  Euro, OtherDay: string;
  Day: TDateTime;
  Failed: Boolean;
begin
  Euro := Txt([$20AC]);
  Day := EncodeDate(2007, 3, 9) + EncodeTime(14, 30, 10, 0);
  CreateArchive('plain.pak', '');
  WriteHex('song.txt', SongHex);
  AddFile('C:\Texts\Song.txt', 'song.txt', Day);
  AddText('notes/M' + Txt([$FC]) + 'nze ' + Euro + '.txt', Mixed, Day);
  AddText('tiny', 'Hi ' + Euro, Day);
  AddText('nothing', '', Day);
  AddText('same', StringOfChar('z', 5), Day);
  Check(EntryCount = 5, 'entries');
  Failed := False;
  try
    AddText('TINY', 'x', Day);
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed, 'name twice');
  CloseArchive;
  CheckHex('plain.pak', PlainHex, 'archive');

  OpenArchive('plain.pak', '');
  Check(ReadText('texts/song.txt') = Song, 'song');
  Check(ReadText('notes/M' + Txt([$FC]) + 'nze ' + Euro + '.txt') = Mixed, 'text with a tree');
  Check(ReadText('tiny') = 'Hi ' + Euro, 'short text');
  Check(ReadText('nothing') = '', 'empty text');
  OtherDay := '2007-03-09'#13#10;
  Check(EntryList('*.TXT') = Row('Texts/Song.txt', '204', '60', 'pairs') + OtherDay +
    Row('notes/M' + Txt([$FC]) + 'nze ' + Euro + '.txt', '400', '128', 'tree') + OtherDay, 'list');
  Check(EntryList('t??y') = Row('tiny', '4', '4', 'store') + OtherDay, 'list with a mask');
  Check(DamagedCount = 0, 'everything can be read');
  ExtractEntry('texts/song.txt', 'copy.txt');
  Check(ReadHex('copy.txt') = SongHex, 'file from the archive');
  CloseArchive;

  CreateArchive('sealed.pak', 'Schl' + Txt([$FC]) + 'ssel ' + Euro + ' 2007 long');
  AddText('song', Song, Day);
  AddText('secret', 'Safe: 11-47-02', Day);
  CloseArchive;
  CheckHex('sealed.pak', SealedHex, 'archive with a password');
  WriteHex('old.pak', OldHex);
  OpenArchive('old.pak', 'Gr' + Txt([$FC, $DF]) + 'e');
  Check(EntryCount = 2, 'entries of the old archive');
  Check(ReadText('b' + Txt([$E4]) + 'r') = 'honey honey honey', 'old text with a password');
  Check(ReadText('zz') = 'aaaaaaaaaaaaaaaaaaaaaaaaab', 'second old text');
  OpenArchive('old.pak', 'Gruesse');
  Check(DamagedCount = 2, 'wrong password');
  Writeln('PASS');
end.
