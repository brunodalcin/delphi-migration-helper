unit BitTools;

interface

function SwapLong(Value: Cardinal): Cardinal;
function RotateLeft(Value: Cardinal; Bits: Byte): Cardinal;
function HexOfBytes(const Data; Size: Integer): string;

implementation

type
  TByteBlock = array[0..MaxInt - 1] of Byte;

function SwapLong(Value: Cardinal): Cardinal;
begin
  Result := (Value shl 24) or ((Value and $FF00) shl 8) or ((Value shr 8) and $FF00) or
    (Value shr 24);
end;

function RotateLeft(Value: Cardinal; Bits: Byte): Cardinal;
begin
  Bits := Bits and 31;
  if Bits = 0 then
    Result := Value
  else
    Result := (Value shl Bits) or (Value shr (32 - Bits));
end;

function HexOfBytes(const Data; Size: Integer): string;
const
  Digits: array[0..15] of Char = ('0', '1', '2', '3', '4', '5', '6', '7', '8', '9',
    'A', 'B', 'C', 'D', 'E', 'F');
var
  I: Integer;
  B: Byte;
begin
  Result := '';
  for I := 0 to Size - 1 do
  begin
    B := TByteBlock(Data)[I];
    Result := Result + Digits[B shr 4] + Digits[B and 15];
  end;
end;

end.
