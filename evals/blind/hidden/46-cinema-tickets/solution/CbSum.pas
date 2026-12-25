unit CbSum;

interface

{ Sum of 32 bits over bytes: the low half adds the bytes, the high half adds the low halves }
function SumOfData(Data: PAnsiChar; Count: Integer): Cardinal;
function SumOfText(const S: string): Cardinal;

implementation

function SumOfData(Data: PAnsiChar; Count: Integer): Cardinal;
var
  A, B: Cardinal;
begin
  A := 1;
  B := 0;
  while Count > 0 do
  begin
    A := (A + Ord(Data^)) and $FFFF;
    B := (B + A) and $FFFF;
    Inc(Data);
    Dec(Count);
  end;
  Result := (B shl 16) or A;
end;

function SumOfText(const S: string): Cardinal;
var
  Bytes: AnsiString;
begin
  Bytes := AnsiString(S);
  Result := SumOfData(PAnsiChar(Bytes), Length(Bytes));
end;

end.
