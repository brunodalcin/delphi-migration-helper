unit LogFrame;

interface

uses Classes;

const
  CommandRead = 'R';       { asks for readings, from a number on }
  CommandData = 'D';       { readings }
  CommandName = 'N';       { name of the place }
  CommandClock = 'T';      { sets the clock }

type
  { STX, address, command, length, data, CRC with the highest byte first, ETX }
  TFrame = class
  public
    Address: Byte;
    Command: AnsiChar;
    Data: AnsiString;
    constructor Create(AAddress: Byte; ACommand: AnsiChar; const AData: AnsiString);
    function Encode: AnsiString;
    function ByteAt(Index: Integer): Byte;
    function WordAt(Index: Integer): Word;
    function LongAt(Index: Integer): LongWord;
  end;

  TFrameList = class
  private
    FFrames: TList;
    FDamaged: Integer;
    function GetCount: Integer;
    function GetFrame(Index: Integer): TFrame;
  public
    constructor Create;
    destructor Destroy; override;

    { Takes all frames of what came from the line. Noise between them is ignored. }
    procedure Parse(const Received: AnsiString);
    property Count: Integer read GetCount;
    property Frames[Index: Integer]: TFrame read GetFrame; default;
    property Damaged: Integer read FDamaged;
  end;

{ A number as it goes in the data of a frame }
function LongData(Value: LongWord): AnsiString;

implementation

uses SysUtils, LogBytes;

const
  Stx = AnsiChar(#2);
  Etx = AnsiChar(#3);
  Around = 7;              { bytes of a frame besides the data }

function CrcOf(const Text: AnsiString): Word;
var
  I: Integer;
begin
  Result := $FFFF;
  for I := 1 to Length(Text) do
    Result := Crc16(Result, Ord(Text[I]));
end;

function LongData(Value: LongWord): AnsiString;
begin
  SetLength(Result, 4);
  Result[1] := AnsiChar(Value shr 24);
  Result[2] := AnsiChar(Value shr 16 and $FF);
  Result[3] := AnsiChar(Value shr 8 and $FF);
  Result[4] := AnsiChar(Value and $FF);
end;

constructor TFrame.Create(AAddress: Byte; ACommand: AnsiChar; const AData: AnsiString);
begin
  inherited Create;
  Address := AAddress;
  Command := ACommand;
  Data := AData;
end;

function TFrame.Encode: AnsiString;
var
  Crc: Word;
begin
  Result := AnsiChar(Address) + Command + AnsiChar(Length(Data)) + Data;
  Crc := CrcOf(Result);
  Result := Stx + Result + AnsiChar(Hi(Crc)) + AnsiChar(Lo(Crc)) + Etx;
end;

{ Positions of the data begin at zero. }
function TFrame.ByteAt(Index: Integer): Byte;
begin
  Result := Ord(Data[Index + 1]);
end;

function TFrame.WordAt(Index: Integer): Word;
var
  Value: Word;
begin
  Move(Data[Index + 1], Value, SizeOf(Value));
  Result := Swap16(Value);
end;

function TFrame.LongAt(Index: Integer): LongWord;
var
  Value: LongWord;
begin
  Move(Data[Index + 1], Value, SizeOf(Value));
  Result := Swap32(Value);
end;

constructor TFrameList.Create;
begin
  inherited Create;
  FFrames := TList.Create;
end;

destructor TFrameList.Destroy;
var
  I: Integer;
begin
  for I := 0 to FFrames.Count - 1 do
    TFrame(FFrames[I]).Free;
  FFrames.Free;
  inherited Destroy;
end;

function TFrameList.GetCount: Integer;
begin
  Result := FFrames.Count;
end;

function TFrameList.GetFrame(Index: Integer): TFrame;
begin
  Result := TFrame(FFrames[Index]);
end;

procedure TFrameList.Parse(const Received: AnsiString);
var
  Start, Size: Integer;
  Body: AnsiString;
begin
  Start := 1;
  while Start + Around - 1 <= Length(Received) do
  begin
    if Received[Start] <> Stx then
    begin
      Inc(Start);
      Continue;
    end;
    Size := Ord(Received[Start + 3]);
    if (Start + Around + Size - 1 > Length(Received)) or
      (Received[Start + Around + Size - 1] <> Etx) then
    begin
      Inc(FDamaged);
      Inc(Start);
      Continue;
    end;
    Body := Copy(Received, Start + 1, Size + 3);
    if CrcOf(Body) <> Ord(Received[Start + Size + 4]) * 256 + Ord(Received[Start + Size + 5]) then
    begin
      Inc(FDamaged);
      Inc(Start);
      Continue;
    end;
    FFrames.Add(TFrame.Create(Ord(Body[1]), Body[2], Copy(Body, 4, Size)));
    Inc(Start, Around + Size);
  end;
end;

end.
