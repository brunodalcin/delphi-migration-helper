program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, ColdDesk;
const
  Eol = #13#10;

function TextOf(const FileName: string): string;
var
  F: TextFile;
  Line: string;
begin
  Result := '';
  if not FileExists(FileName) then
    Exit;
  AssignFile(F, FileName);
  Reset(F);
  while not Eof(F) do
  begin
    Readln(F, Line);
    Result := Result + Line + Eol;
  end;
  CloseFile(F);
end;

function CaptureRefused(const FileName: string): Boolean;
begin
  Result := False;
  try
    ImportCapture(FileName);
  except
    on Exception do
      Result := True;
  end;
end;

{ The program of the alarm runs by itself: ten seconds are enough for it. }
function WaitFor(const FileName: string): Boolean;
var
  I: Integer;
begin
  for I := 1 to 100 do
  begin
    Result := FileExists(FileName);
    if Result then
      Exit;
    Sleep(100);
  end;
end;

var
  Room, Chart, Text: string;
  Day: TDateTime;
begin
  Room := 'C' + Txt([$E2]) + 'mara ' + Txt([$2013]) + ' 2';
  Day := EncodeDate(2004, 3, 15);
  CreateDir('days');
  OpenStore('days\');
  AddPlace(12, 'New room', 2, 8, 20);
  AddPlace(5, 'Truck 7', -22, -16, 15);
  WriteHex('first.bin', '00FF96020C4E0C43E26D617261209620322F42E6F2030205442C0000008207E81F00FF' +
    '48000007E82608FF42000007E82D10FFA1010007E831C0FFA9010007E83670FF6A0000' +
    '28DF035502054E0557726E6E67461D03020C44440000000007E7B588002D000007E7C3' +
    '980034000007E7D1A80000020007E7DFB88000000007E7EDC8003D000007E7FBD8FFFD' +
    '000007E7FE30001E000007E8FDA800630100D07803');
  Check(ImportCapture('first.bin') = '13 readings, 1 names, 1 damaged', 'first capture');
  Check(PlaceName(12) = Room + '/B', 'name sent by the logger');
  WriteHex('second.bin', '0205442C0000008507E831C0FFA9010007E83670FF6A000007E83B20FF4B000007E849' +
    '30FF80000007E84B88FF320000239503');
  Check(ImportCapture('second.bin') = '3 readings, 0 names, 0 damaged', 'second capture');
  WriteHex('unknown.bin', '02094E0158C56303');
  Check(CaptureRefused('unknown.bin'), 'unknown logger refused');

  Check(TextOf('days\Truck 7 2004-03-15.log') = '2004-03-15 08:00:00;-184;-' + Eol +
    '2004-03-15 08:30:00;-190;-' + Eol + '2004-03-15 09:00:00;-95;open' + Eol +
    '2004-03-15 09:20:00;-87;open' + Eol + '2004-03-15 09:40:00;-150;-' + Eol +
    '2004-03-15 10:00:00;-181;-' + Eol + '2004-03-15 11:00:00;-128;-' + Eol +
    '2004-03-15 11:10:00;-206;-' + Eol, 'file of a day');
  Check(TextOf('days\' + Room + '-B 2004-03-15.log') = '2004-03-15 00:30:00;45;-' + Eol +
    '2004-03-15 01:30:00;52;-' + Eol + '2004-03-15 02:30:00;fault;-' + Eol +
    '2004-03-15 03:30:00;fault;-' + Eol + '2004-03-15 04:30:00;61;-' + Eol +
    '2004-03-15 05:30:00;-3;-' + Eol + '2004-03-15 05:40:00;30;-' + Eol +
    '2004-03-15 23:50:00;99;open' + Eol, 'file of another day');

  Check(DaySummary(5, Day) = 'Truck 7 2004-03-15' + Eol + 'Readings 8, faults 0' + Eol +
    'Lowest -20.6, highest -8.7' + Eol + 'Average -15.8, kinetic -14.7' + Eol +
    'Outside 70 minutes, door open 40 minutes' + Eol, 'summary of a day');
  Check(DaySummary(12, Day) = Room + '/B 2004-03-15' + Eol + 'Readings 6, faults 2' + Eol +
    'Lowest -0.3, highest 9.9' + Eol + 'Average 4.5, kinetic 4.7' + Eol +
    'Outside 10 minutes, door open 0 minutes' + Eol, 'summary of another place');
  Check(DaySummary(5, Day + 1) = 'Truck 7 2004-03-16' + Eol + 'No readings' + Eol,
    'day without readings');
  Chart := DayChartText(5, Day);
  Check(Copy(Chart, 1, 22) = 'Truck 7 2004-03-15' + Eol + '00', 'chart of a day');
  Text := '........|.....|..........................';
  Check(Pos('07 ' + Text + Eol + '08 ........|..#..|..........................  -18.7' + Eol +
    '09 ........|.....|....#.....................  -11.0' + Eol +
    '10 ........|...#.|..........................  -18.1' + Eol +
    '11 ........|....#|..........................  -16.7' + Eol + '12 ' + Text + Eol, Chart) > 0,
    'lines of the chart');

  Text := 'Truck 7: -8.7 degrees for 60 minutes since 2004-03-15 09:00:00' + Eol +
    'Truck 7: door open for 40 minutes since 2004-03-15 09:00:00' + Eol +
    Room + '/B: probe without signal for 120 minutes since 2004-03-15 02:30:00' + Eol;
  Check(AlarmsOf(Day, '') = Text, 'alarms of a day');
  Check(AlarmsOf(Day, 'cmd /c echo %s >alarm.tmp && ren alarm.tmp alarm.txt') = Text,
    'alarms with a program');
  Check(WaitFor('alarm.txt'), 'program of the alarms');
  Check(Trim(TextOf('alarm.txt')) =
    'Truck 7: -8.7 degrees for 60 minutes since 2004-03-15 09:00:00', 'text of the alarm');

  RequestReadings('send.bin', EncodeDate(2004, 3, 16) + EncodeTime(7, 45, 30, 0));
  Check(ReadHex('send.bin') = '0205540407E96D1ACFCF03020552040000008AD53303020C540407E96D1ACF5603020C' +
    '520400000008B42A03',
    'bytes for the loggers');

  SavePlaces('places.txt');
  Text := '5;Truck 7;-220;-160;15;138' + Eol + '12;' + Room + '/B;20;80;20;8' + Eol;
  Check(TextOf('places.txt') = Text, 'list of places');
  OpenStore('days');
  LoadPlaces('places.txt');
  Check(PlaceName(12) = Room + '/B', 'place of the list');
  Check(ImportCapture('second.bin') = '0 readings, 0 names, 0 damaged', 'readings not taken twice');
  RenameFile('days\Truck 7 2004-03-15.log', 'days\Truck 7 2003-12-01.log');
  Check(DaySummary(5, EncodeDate(2003, 12, 1)) = 'Truck 7 2003-12-01' + Eol +
    'Readings 8, faults 0' + Eol + 'Lowest -20.6, highest -8.7' + Eol +
    'Average -15.8, kinetic -14.7' + Eol + 'Outside 70 minutes, door open 40 minutes' + Eol,
    'file of a year before');
  Writeln('PASS');
end.
