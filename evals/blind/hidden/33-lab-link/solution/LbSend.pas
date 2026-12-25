unit LbSend;

interface

uses Classes;

type
  { Collects what goes to the serial port. }
  TSendBuffer = class
  private
    FData: PAnsiChar;
    FSize: Integer;
    FCapacity: Integer;
  public
    destructor Destroy; override;
    procedure Add(const Text: AnsiString);
    procedure SaveToFile(const FileName: string);
    property Size: Integer read FSize;
  end;

{ Writes the tests that the analyzer has to do, one message for each sample. Orders holds lines
  such as "4711=GLU,NA"; the frames are in docs/worklist.md }
procedure WriteWorklist(const FileName: string; Orders, Names: TStrings);

implementation

uses SysUtils, LbTypes, LbAscii, LbFrame, LbFields;

const
  GrowBy = 64;

destructor TSendBuffer.Destroy;
begin
  FreeMem(FData);
  inherited Destroy;
end;

procedure TSendBuffer.Add(const Text: AnsiString);
begin
  if Text = '' then
    Exit;
  if FSize + Length(Text) > FCapacity then
  begin
    FCapacity := FSize + Length(Text) + GrowBy;
    ReallocMem(FData, FCapacity);
  end;
  Move(Text[1], (FData + FSize)^, Length(Text));
  Inc(FSize, Length(Text));
end;

procedure TSendBuffer.SaveToFile(const FileName: string);
var
  F: TFileStream;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    F.WriteBuffer(FData^, FSize);
  finally
    F.Free;
  end;
end;

function TestList(const Codes: string): string;
begin
  Result := '^^^' + StringReplace(Codes, ',', '\^^^', [rfReplaceAll]);
end;

procedure WriteWorklist(const FileName: string; Orders, Names: TStrings);
var
  Buffer: TSendBuffer;
  I, Number: Integer;

  procedure Send(const Rec: string);
  begin
    Buffer.Add(AnsiString(BuildFrame(Number, Rec + CR, True)));
    Inc(Number);
  end;

begin
  Buffer := TSendBuffer.Create;
  try
    for I := 0 to Orders.Count - 1 do
    begin
      Number := 1;
      Buffer.Add(ENQ);
      Send('H|\^&|||HOST');
      Send(Format('P|%d|%s||%s', [1, Orders.Names[I],
        EscapeText(Names.Values[Orders.Names[I]])]));
      Send(Format('O|1|%s||%s|R', [Orders.Names[I],
        TestList(Orders.Values[Orders.Names[I]])]));
      Send('L|1|N');
      Buffer.Add(EOT);
    end;
    if Buffer.Size = 0 then
      raise ELabError.Create('There is nothing to order');
    Buffer.SaveToFile(FileName);
  finally
    Buffer.Free;
  end;
end;

end.
