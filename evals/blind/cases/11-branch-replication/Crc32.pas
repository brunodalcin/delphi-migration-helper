unit Crc32;

interface

function UpdateCrc(Crc: LongWord; Data: Pointer; Size: Integer): LongWord;
function CrcOf(Data: Pointer; Size: Integer): LongWord;

implementation

type
  PByteItem = ^Byte;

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
      if Odd(Value) then
        Value := (Value shr 1) xor $EDB88320
      else
        Value := Value shr 1;
    Table[I] := Value;
  end;
end;

function UpdateCrc(Crc: LongWord; Data: Pointer; Size: Integer): LongWord;
var
  P: PByteItem;
  I: Integer;
begin
  Result := Crc;
  P := Data;
  for I := 1 to Size do
  begin
    Result := Table[Byte(Result) xor P^] xor (Result shr 8);
    Inc(P);
  end;
end;

function CrcOf(Data: Pointer; Size: Integer): LongWord;
begin
  Result := not UpdateCrc($FFFFFFFF, Data, Size);
end;

initialization
  MakeTable;

end.
