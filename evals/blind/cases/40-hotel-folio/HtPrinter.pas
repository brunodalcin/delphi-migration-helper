unit HtPrinter;

interface

uses Classes;

{ Makes Write and Writeln go to a stream, as AssignPrn does for the printer }
procedure AssignStream(var F: TextFile; Stream: TStream);

implementation

uses SysUtils;

type
  PStreamSlot = ^Integer;

function StreamOf(var F: TTextRec): TStream;
begin
  Result := TStream(PStreamSlot(@F.UserData)^);
end;

function DeviceWrite(var F: TTextRec): Integer;
begin
  if F.BufPos > 0 then
    StreamOf(F).WriteBuffer(F.BufPtr^, F.BufPos);
  F.BufPos := 0;
  Result := 0;
end;

function DeviceIgnore(var F: TTextRec): Integer;
begin
  Result := 0;
end;

function DeviceOpen(var F: TTextRec): Integer;
begin
  F.InOutFunc := @DeviceWrite;
  F.FlushFunc := @DeviceWrite;
  F.CloseFunc := @DeviceIgnore;
  F.Mode := fmOutput;
  F.BufPos := 0;
  Result := 0;
end;

procedure AssignStream(var F: TextFile; Stream: TStream);
begin
  AssignFile(F, 'STREAM');
  TTextRec(F).OpenFunc := @DeviceOpen;
  PStreamSlot(@TTextRec(F).UserData)^ := Integer(Stream);
end;

end.
