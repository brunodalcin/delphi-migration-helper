unit FrameCheck;

interface

function XorCheck(Data: Pointer; Size: Integer): Byte;

implementation

function XorCheck(Data: Pointer; Size: Integer): Byte;
var
  P: PByte;
begin
  Result := 0;
  P := PByte(Data);
  while Size > 0 do
  begin
    Result := Result xor P^;
    Inc(P);
    Dec(Size);
  end;
end;

end.
