unit PkGate;

interface

type
  TGateCommand = (gcOpen, gcClose, gcMessage, gcCount);

  { The commands for the controller of the barriers. One file takes the place of the cable while
    a lane is tested. The bytes are in docs/barrier-commands.md }
  TGateLink = class
  private
    FFileName: string;
    FSequence: Word;
    procedure Send(Lane: Byte; Command: TGateCommand; const Data: string);
  public
    constructor Create(const AFileName: string);
    procedure OpenBarrier(Lane: Byte);
    procedure ShowCount(Lane: Byte; FreePlaces: Integer);
    procedure ShowMessage(Lane: Byte; const Text: string);
  end;

implementation

uses SysUtils, Classes, PkTypes;

const
  StartByte = #$7E;
  MaxText = 40;

constructor TGateLink.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
end;

function PackLong(Value: LongInt): string;
begin
  SetLength(Result, SizeOf(Value));
  Move(Value, Result[1], SizeOf(Value));
end;

function PackWord(Value: Word): string;
begin
  SetLength(Result, SizeOf(Value));
  Move(Value, Result[1], SizeOf(Value));
end;

procedure TGateLink.Send(Lane: Byte; Command: TGateCommand; const Data: string);
var
  F: TFileStream;
  Frame: string;
  I: Integer;
  Check: Byte;
begin
  Inc(FSequence);
  Frame := Chr(Lane) + Chr(Ord(Command) + 1) + PackWord(FSequence) + Chr(Length(Data)) + Data;
  Check := 0;
  for I := 1 to Length(Frame) do
    Check := Check xor Ord(Frame[I]);
  Frame := StartByte + Frame + Chr(Check);
  if FileExists(FFileName) then
    F := TFileStream.Create(FFileName, fmOpenReadWrite)
  else
    F := TFileStream.Create(FFileName, fmCreate);
  try
    F.Seek(0, soFromEnd);
    F.WriteBuffer(Frame[1], Length(Frame));
  finally
    F.Free;
  end;
end;

procedure TGateLink.OpenBarrier(Lane: Byte);
begin
  Send(Lane, gcOpen, '');
end;

procedure TGateLink.ShowCount(Lane: Byte; FreePlaces: Integer);
begin
  Send(Lane, gcCount, PackLong(FreePlaces));
end;

procedure TGateLink.ShowMessage(Lane: Byte; const Text: string);
begin
  if Text = '' then
    raise EGarageError.Create('There is nothing to show');
  Send(Lane, gcMessage, Copy(Text, 1, MaxText));
end;

end.
