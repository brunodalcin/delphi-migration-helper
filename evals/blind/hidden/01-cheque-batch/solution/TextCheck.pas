unit TextCheck;

interface

function UpdateCheck(Check: Word; Data: Pointer; Size: Integer): Word;
function CheckOfText(const Text: string): Word;

implementation

type
  PByteItem = ^Byte;

function UpdateCheck(Check: Word; Data: Pointer; Size: Integer): Word;
var
  P: PByteItem;
  I, Bit: Integer;
begin
  Result := Check;
  P := Data;
  for I := 1 to Size do
  begin
    Result := Result xor P^;
    for Bit := 1 to 8 do
      if Odd(Result) then
        Result := (Result shr 1) xor $A001
      else
        Result := Result shr 1;
    Inc(P);
  end;
end;

function CheckOfText(const Text: string): Word;
var
  Raw: AnsiString;
begin
  Raw := AnsiString(Text);
  Result := UpdateCheck($FFFF, Pointer(Raw), Length(Raw));
end;

end.
