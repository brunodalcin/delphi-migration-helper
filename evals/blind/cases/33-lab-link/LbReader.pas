unit LbReader;

interface

uses LbCapture;

type
  TReaderStats = record
    Frames: Integer;
    Rejected: Integer;
    Records: Integer;
  end;

{ Takes the capture apart and posts one event for each record of interest. }
function ReadCapture(Capture: TCapture): TReaderStats;

implementation

uses SysUtils, LbTypes, LbAscii, LbFrame, LbFields, LbQueue;

type
  TRecordReader = class
  private
    FStats: TReaderStats;
    FText: string;
    FLastNumber: Integer;
    FPatientId: string;
    FPatientName: string;
    FSample: string;
    procedure HandleRecord(const Rec: string);
    procedure HandleFrame(const Data: string);
    procedure Reset;
  end;

procedure TRecordReader.Reset;
begin
  FText := '';
  FLastNumber := 0;
  FPatientId := '';
  FPatientName := '';
  FSample := '';
end;

{ P|1|id||name and O|1|sample and R|1|^^^test|value }
procedure TRecordReader.HandleRecord(const Rec: string);
var
  Name: string;
begin
  Inc(FStats.Records);
  case Rec[1] of
    'P':
      begin
        FPatientId := FieldOf(Rec, 3);
        Name := FieldOf(Rec, 5);
        FPatientName := Unescape(PartOf(Name, 1));
        if PartOf(Name, 2) <> '' then
          FPatientName := FPatientName + ', ' + Unescape(PartOf(Name, 2));
        FSample := '';
      end;
    'O':
      begin
        FSample := FieldOf(Rec, 3);
        PostEvent(evPatient, FSample, FPatientName, FPatientId);
      end;
    'R':
      begin
        if FSample = '' then
          raise ELabError.Create('A result came before its order');
        PostEvent(evResult, FSample, PartOf(FieldOf(Rec, 3), 4), FieldOf(Rec, 4));
      end;
    'L':
      PostEvent(evEnd, FSample, '', '');
  end;
end;

{ A frame with the number of the one before is a repetition: the analyzer did not see the ACK. }
procedure TRecordReader.HandleFrame(const Data: string);
var
  Frame: TFrame;
  P: Integer;
begin
  try
    Frame := ParseFrame(Data);
  except
    on EFrameError do
    begin
      Inc(FStats.Rejected);
      Exit;
    end;
  end;
  if (FStats.Frames > 0) and (Frame.Number = FLastNumber) then
    Exit;
  Inc(FStats.Frames);
  FLastNumber := Frame.Number;
  FText := FText + Frame.Text;
  if not Frame.Last then
    Exit;
  repeat
    P := Pos(CR, FText);
    if P > 1 then
      HandleRecord(Copy(FText, 1, P - 1));
    Delete(FText, 1, P);
  until P = 0;
  FText := '';
end;

function ReadCapture(Capture: TCapture): TReaderStats;
var
  Reader: TRecordReader;
begin
  Reader := TRecordReader.Create;
  try
    while not Capture.AtEnd do
      case Capture.Peek of
        STX:
          Reader.HandleFrame(Capture.UpTo(LF));
        ENQ:
          begin
            Reader.Reset;
            Capture.Next;
          end;
      else
        Capture.Next;
      end;
    Result := Reader.FStats;
  finally
    Reader.Free;
  end;
end;

end.
