unit BvCrc;

interface

uses Classes;

function CrcOfBuffer(Data: PAnsiChar; Count: Integer): Cardinal;
function CrcOfStream(Stream: TStream): Cardinal;

implementation

var
  Table: array[0..255] of Cardinal;

procedure MakeTable;
var
  I, Bit: Integer;
  Value: Cardinal;
begin
  for I := 0 to 255 do
  begin
    Value := I;
    for Bit := 1 to 8 do
      if Odd(Value) then
        Value := (Value shr 1) xor $EDB88320
      else
        Value := Value shr 1;
    Table[I] := Value;
  end;
end;

function Continue32(Crc: Cardinal; Data: PAnsiChar; Count: Integer): Cardinal;
begin
  Result := Crc;
  while Count > 0 do
  begin
    Result := (Result shr 8) xor Table[Byte(Result) xor Byte(Data^)];
    Inc(Data);
    Dec(Count);
  end;
end;

function CrcOfBuffer(Data: PAnsiChar; Count: Integer): Cardinal;
begin
  Result := not Continue32($FFFFFFFF, Data, Count);
end;

function CrcOfStream(Stream: TStream): Cardinal;
var
  Buffer: array[0..1023] of Byte;
  Count: Integer;
begin
  Result := $FFFFFFFF;
  Stream.Position := 0;
  repeat
    Count := Stream.Read(Buffer, SizeOf(Buffer));
    Result := Continue32(Result, @Buffer, Count);
  until Count = 0;
  Result := not Result;
end;

initialization
  MakeTable;

end.
