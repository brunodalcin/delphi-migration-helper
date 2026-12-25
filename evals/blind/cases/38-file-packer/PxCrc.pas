unit PxCrc;

interface

uses Classes;

{ The CRC-32 that zip files have, too }
function CrcOfBuffer(const Buffer; Count: Integer): LongWord;
function CrcOfStream(Stream: TCustomMemoryStream): LongWord;

implementation

var
  Table: array[Byte] of LongWord;

procedure MakeTable;
var
  I, Bit: Integer;
  Value: LongWord;
begin
  for I := 0 to 255 do
  begin
    Value := I;
    for Bit := 1 to 8 do
      if Value and 1 <> 0 then
        Value := (Value shr 1) xor $EDB88320
      else
        Value := Value shr 1;
    Table[I] := Value;
  end;
end;

function CrcOfBuffer(const Buffer; Count: Integer): LongWord;
var
  P: ^Byte;
  I: Integer;
begin
  Result := $FFFFFFFF;
  P := @Buffer;
  for I := 1 to Count do
  begin
    Result := (Result shr 8) xor Table[(Result xor P^) and $FF];
    Inc(P);
  end;
  Result := not Result;
end;

function CrcOfStream(Stream: TCustomMemoryStream): LongWord;
begin
  Result := CrcOfBuffer(Stream.Memory^, Stream.Size);
end;

initialization
  MakeTable;

end.
