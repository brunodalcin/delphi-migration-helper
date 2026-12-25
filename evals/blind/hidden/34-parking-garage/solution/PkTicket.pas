unit PkTicket;

interface

{ The number below the bar code of a ticket. The rule is in docs/ticket-number.md }
function TicketCode(Garage, Serial: Integer): string;
{ Returns the serial number, or raises an error when the code is not from this garage. }
function SerialOf(Garage: Integer; const Code: string): Integer;

implementation

uses SysUtils, PkTypes;

const
  Mixer = $5A17C3E9;
  CodeSize = 11;

function RotateLeft(Value: LongWord; Bits: Byte): LongWord;
begin
  Bits := Bits and 31;
  if Bits = 0 then
    Result := Value
  else
    Result := (Value shl Bits) or (Value shr (32 - Bits));
end;

function CheckDigit(const Digits: string): Integer;
var
  I, Digit, Sum: Integer;
begin
  Sum := 0;
  for I := 1 to Length(Digits) do
  begin
    Digit := Ord(Digits[I]) - Ord('0');
    if Odd(I) then
      Digit := Digit * 3;
    Inc(Sum, Digit);
  end;
  Result := (10 - Sum mod 10) mod 10;
end;

function Hide(Garage: Integer; Value: LongWord): LongWord;
begin
  Result := RotateLeft(Value xor Mixer, 3 + Garage mod 19);
end;

function Show(Garage: Integer; Value: LongWord): LongWord;
begin
  Result := RotateLeft(Value, 29 - Garage mod 19) xor Mixer;
end;

function TicketCode(Garage, Serial: Integer): string;
var
  Hidden: Int64;
begin
  if (Serial < 1) or (Garage < 0) then
    raise EGarageError.CreateFmt('Wrong serial number %d', [Serial]);
  Hidden := Hide(Garage, LongWord(Serial));
  Result := Format('%.10d', [Hidden]);
  Result := Result + IntToStr(CheckDigit(Result));
end;

function SerialOf(Garage: Integer; const Code: string): Integer;
var
  Hidden: Int64;
  Value: LongWord;
begin
  Hidden := StrToInt64Def(Copy(Code, 1, CodeSize - 1), -1);
  if (Length(Code) <> CodeSize) or (Hidden < 0) or (Hidden > High(LongWord)) then
    raise EGarageError.CreateFmt('"%s" is not a ticket', [Code]);
  if IntToStr(CheckDigit(Copy(Code, 1, CodeSize - 1))) <> Code[CodeSize] then
    raise EGarageError.CreateFmt('Ticket %s was not read well', [Code]);
  Value := Show(Garage, LongWord(Hidden));
  if (Value = 0) or (Value > 99999999) then
    raise EGarageError.CreateFmt('Ticket %s is from another garage', [Code]);
  Result := Value;
end;

end.
