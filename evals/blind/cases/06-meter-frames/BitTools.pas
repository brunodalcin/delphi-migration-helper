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
  asm
    mov   eax, Value
    bswap eax
    mov   Result, eax
  end;
end;

function RotateLeft(Value: Cardinal; Bits: Byte): Cardinal;
begin
  asm
    mov   eax, Value
    mov   cl, Bits
    rol   eax, cl
    mov   Result, eax
  end;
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
