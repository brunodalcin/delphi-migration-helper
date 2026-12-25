unit PdCodes;

interface

{ Parcel codes have two letters, eight digits, a check digit and two letters for the country }
function CheckDigit(const Digits: string): Char;
function MakeCode(const Service: string; Number: Integer; const Country: string): string;
function CodeIsValid(const Code: string): Boolean;
{ The text for the font of bar codes 128 B }
function Bars128(const Code: string): string;

implementation

uses SysUtils, PdTypes, PdText;

const
  Weights: array[1..8] of Integer = (8, 6, 4, 2, 3, 5, 9, 7);
  StartB = #204;
  StopBar = #206;

function CheckDigit(const Digits: string): Char;
var
  I, Sum: Integer;
begin
  Sum := 0;
  for I := 1 to 8 do
    Sum := Sum + (Ord(Digits[I]) - Ord('0')) * Weights[I];
  Sum := 11 - Sum mod 11;
  if Sum = 10 then
    Sum := 0
  else if Sum = 11 then
    Sum := 5;
  Result := Chr(Ord('0') + Sum);
end;

function MakeCode(const Service: string; Number: Integer; const Country: string): string;
var
  Digits: string;
begin
  if (Length(Service) <> 2) or (Length(Country) <> 2) then
    raise EDepotError.Create('Service and country have two letters');
  Digits := NumberTo(Number, 8);
  Result := UpperCase(Service) + Digits + CheckDigit(Digits) + UpperCase(Country);
end;

function CodeIsValid(const Code: string): Boolean;
var
  Digits: string;
begin
  Digits := Copy(Code, 3, 8);
  Result := (Length(Code) = 13) and AllDigits(Digits) and
    (Code[1] in ['A'..'Z']) and (Code[2] in ['A'..'Z']) and
    (Code[12] in ['A'..'Z']) and (Code[13] in ['A'..'Z']) and
    (Code[11] = CheckDigit(Digits));
end;

function Bars128(const Code: string): string;
var
  I, Sum: Integer;
begin
  Sum := 104;
  Result := StartB;
  for I := 1 to Length(Code) do
  begin
    Sum := Sum + I * (Ord(Code[I]) - 32);
    Result := Result + Code[I];
  end;
  Sum := Sum mod 103;
  if Sum < 95 then
    Result := Result + Chr(Sum + 32)
  else
    Result := Result + Chr(Sum + 100);
  Result := Result + StopBar;
end;

end.
