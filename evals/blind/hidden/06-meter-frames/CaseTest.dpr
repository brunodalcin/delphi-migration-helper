program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, Classes, TestKit, FrameCursor, MeterFrames;
const
  OldLog = 'AA550108010203046B57683D31353233C2EE6D73AA550316A0B0C0D056697369746120646F2074E9' +
    '636E69636F2096206F6BD2A121B7';
var
  Note: string;
  Lines: TStringList;
begin
  Note := 'Visita do t' + Txt([$E9]) + 'cnico ' + Txt([$2013]) + ' ok';
  Check(FrameHex(1, $01020304, 'kWh=1523') = 'AA550108010203046B57683D31353233C2EE6D73', 'bytes of a frame');
  Check(FrameHex(2, $FFEE0001, '') = 'AA550200FFEE00014B2D9659', 'bytes of a frame without text');
  AppendFrame('new.log', 1, $01020304, 'kWh=1523');
  AppendFrame('new.log', 3, $A0B0C0D0, Note);
  Check(ReadHex('new.log') = OldLog, 'bytes of the log');
  WriteHex('old.log', OldLog);
  Lines := TStringList.Create;
  try
    ListFrames('old.log', Lines);
    Check(Lines.Count = 2, 'frames in the old log');
    Check(Lines[0] = 'reading 01020304 kWh=1523', 'first frame of the old log');
    Check(Lines[1] = 'note A0B0C0D0 ' + Note, 'second frame of the old log');
  finally
    Lines.Free;
  end;
  Check(CountKind('old.log', 3) = 1, 'notes in the old log');
  Check(BytesBetween(FakePointer, MoveBy(FakePointer, 24)) = 24, 'bytes between');
  Check(MoveBy(MoveBy(FakePointer, 24), -24) = FakePointer, 'move by');
  Writeln('PASS');
end.
