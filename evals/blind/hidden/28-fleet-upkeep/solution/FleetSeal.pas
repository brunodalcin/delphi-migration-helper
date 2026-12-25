unit FleetSeal;

interface

{ The CRC-32 of the text, in eight hexadecimal digits. It is the last line of the file, so
  that a file changed by hand is noticed. }
function SealOf(const Text: string): string;

implementation

uses SysUtils;

var
  Table: array[Byte] of LongWord;

procedure BuildTable;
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

function UpdateCrc(Crc: LongWord; const Buffer; Count: Integer): LongWord;
var
  P: PByte;
begin
  P := @Buffer;
  while Count > 0 do
  begin
    Crc := (Crc shr 8) xor Table[Byte(Crc xor P^)];
    Inc(P);
    Dec(Count);
  end;
  Result := Crc;
end;

function SealOf(const Text: string): string;
var
  Crc: LongWord;
  Raw: AnsiString;
begin
  Crc := $FFFFFFFF;
  Raw := AnsiString(Text);
  if Raw <> '' then
    Crc := UpdateCrc(Crc, Raw[1], Length(Raw));
  Result := IntToHex(Crc xor $FFFFFFFF, 8);
end;

initialization
  BuildTable;

end.
