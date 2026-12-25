unit ColdImport;

interface

uses ColdPlaces;

type
  TImportResult = record
    Readings: Integer;
    Names: Integer;
    Damaged: Integer;
  end;

{ Takes what the gateway received: readings go to the files of their days and names to the
  list of places }
function ImportLine(Places: TPlaceList; const FileName, Folder: string): TImportResult;

{ Puts in the file for the gateway a request to each logger, from the reading that is
  missing on, and the clock when Clock is not zero }
procedure WriteRequests(Places: TPlaceList; const FileName: string; Clock: TDateTime);

implementation

uses SysUtils, ColdTypes, ColdReadings, LogBytes, LogFrame, LogLine;

const
  ReadingSize = 8;
  FlagDoor = 1;
  FlagFault = 2;

{ Four bytes with the number of the first reading, and then for each one the moment (4), the
  tenths of a degree (2), the flags (1) and a spare byte }
function TakeReadings(Place: TPlace; Frame: TFrame; const Folder: string): Integer;
var
  Number: LongWord;
  I, Start, Count: Integer;
  Reading: TReading;
begin
  Result := 0;
  if (Length(Frame.Data) < 4) or ((Length(Frame.Data) - 4) mod ReadingSize <> 0) then
    raise EColdError.CreateFmt('Logger %d sent readings of a wrong size', [Place.Address]);
  Number := Frame.LongAt(0);
  Count := (Length(Frame.Data) - 4) div ReadingSize;
  for I := 0 to Count - 1 do
  begin
    if Number + LongWord(I) < Place.NextNumber then
      Continue;
    Start := 4 + I * ReadingSize;
    Reading.Moment := MomentOfSeconds(Frame.LongAt(Start));
    Reading.Tenths := SmallInt(Frame.WordAt(Start + 4));
    Reading.DoorOpen := Frame.ByteAt(Start + 6) and FlagDoor <> 0;
    Reading.Fault := (Frame.ByteAt(Start + 6) and FlagFault <> 0) or
      (Reading.Tenths = FaultTenths);
    AppendReading(Place, Folder, Reading);
    Place.NextNumber := Number + LongWord(I) + 1;
    Inc(Result);
  end;
end;

function ImportLine(Places: TPlaceList; const FileName, Folder: string): TImportResult;
var
  Line: TLogLine;
  Frames: TFrameList;
  I: Integer;
  Place: TPlace;
begin
  Result.Readings := 0;
  Result.Names := 0;
  Frames := TFrameList.Create;
  try
    Line := TLogLine.Create(FileName, False);
    try
      Frames.Parse(Line.ReceiveAll);
    finally
      Line.Free;
    end;
    Result.Damaged := Frames.Damaged;
    for I := 0 to Frames.Count - 1 do
    begin
      Place := Places.Find(Frames[I].Address);
      case Frames[I].Command of
        CommandData:
          Inc(Result.Readings, TakeReadings(Place, Frames[I], Folder));
        CommandName:
          begin
            Place.Name := Trim(string(Frames[I].Data));
            Inc(Result.Names);
          end;
      end;
    end;
  finally
    Frames.Free;
  end;
end;

procedure SendFrame(Line: TLogLine; Address: Integer; Command: AnsiChar; const Data: AnsiString);
var
  Frame: TFrame;
begin
  Frame := TFrame.Create(Address, Command, Data);
  try
    Line.Send(Frame.Encode);
  finally
    Frame.Free;
  end;
end;

procedure WriteRequests(Places: TPlaceList; const FileName: string; Clock: TDateTime);
var
  Line: TLogLine;
  I: Integer;
begin
  Line := TLogLine.Create(FileName, True);
  try
    for I := 0 to Places.Count - 1 do
    begin
      if Clock <> 0 then
        SendFrame(Line, Places[I].Address, CommandClock, LongData(SecondsOfMoment(Clock)));
      SendFrame(Line, Places[I].Address, CommandRead, LongData(Places[I].NextNumber));
    end;
  finally
    Line.Free;
  end;
end;

end.
