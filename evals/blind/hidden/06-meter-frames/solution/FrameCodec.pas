unit FrameCodec;

interface

uses FrameTypes;

function EncodeFrame(Kind: Byte; Serial: Cardinal; const Text: string;
  var Buffer: TFrameBuffer): Integer;
function DecodeFrame(Data: Pointer; Available: Integer; out Kind: Byte;
  out Serial: Cardinal; out Text: string): Integer;

implementation

uses SysUtils, BitTools, FrameCursor;

const
  CheckStart = $1D0F51AB;

function CheckOf(Data: Pointer; Size: Integer): Cardinal;
var
  I: Integer;
begin
  Result := CheckStart;
  for I := 0 to Size - 1 do
    Result := RotateLeft(Result, 5) xor PByteArray(Data)^[I];
end;

function EncodeFrame(Kind: Byte; Serial: Cardinal; const Text: string;
  var Buffer: TFrameBuffer): Integer;
var
  Head: PFrameHead;
  Check: Cardinal;
  Raw: AnsiString;
begin
  Raw := AnsiString(Text);
  if Length(Raw) > MaxText then
    raise EFrameError.CreateFmt('Text of %d characters is too long', [Length(Raw)]);
  FillChar(Buffer, SizeOf(Buffer), 0);
  Head := @Buffer;
  Head^.Sync := FrameSync;
  Head^.Kind := Kind;
  Head^.TextSize := Length(Raw);
  Head^.Serial := SwapLong(Serial);
  Result := SizeOf(TFrameHead);
  if Raw <> '' then
    Move(Raw[1], Buffer[Result], Length(Raw));
  Inc(Result, Length(Raw));
  Check := SwapLong(CheckOf(@Buffer, Result));
  Move(Check, Buffer[Result], SizeOf(Check));
  Inc(Result, SizeOf(Check));
end;

function DecodeFrame(Data: Pointer; Available: Integer; out Kind: Byte;
  out Serial: Cardinal; out Text: string): Integer;
var
  Head: PFrameHead;
  Body: Integer;
  Raw: AnsiString;
begin
  Head := Data;
  if (Available < SizeOf(TFrameHead)) or (Head^.Sync <> FrameSync) then
    raise EFrameError.Create('Frame does not start with the sync mark');
  Body := SizeOf(TFrameHead) + Head^.TextSize;
  Result := Body + SizeOf(Cardinal);
  if Available < Result then
    raise EFrameError.Create('Frame is not complete');
  if SwapLong(PCardinalValue(MoveBy(Data, Body))^) <> CheckOf(Data, Body) then
    raise EFrameError.Create('Frame check does not match');
  Kind := Head^.Kind;
  Serial := SwapLong(Head^.Serial);
  SetString(Raw, PAnsiChar(MoveBy(Data, SizeOf(TFrameHead))), Head^.TextSize);
  Text := string(Raw);
end;

end.
