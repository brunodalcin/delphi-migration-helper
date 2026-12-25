unit CgNumbers;

interface

{ Numbers of containers after ISO 6346: four letters, six digits and a check digit }
function CheckDigitOf(const Number: string): Integer;
function CleanNumber(const Number: string): string;
function ShownNumber(const Number: string): string;

implementation

uses SysUtils, CgTypes;

const
  NumberSize = 11;

{ A is 10, B is 12 and so on: multiples of 11 are left out. }
function LetterValue(Letter: Char): Integer;
var
  I: Integer;
begin
  Result := 10;
  for I := Ord('A') + 1 to Ord(Letter) do
  begin
    Inc(Result);
    if Result mod 11 = 0 then
      Inc(Result);
  end;
end;

function CheckDigitOf(const Number: string): Integer;
var
  I, Sum, Value: Integer;
begin
  Sum := 0;
  for I := 1 to NumberSize - 1 do
  begin
    if I <= 4 then
      Value := LetterValue(Number[I])
    else
      Value := Ord(Number[I]) - Ord('0');
    Inc(Sum, Value shl (I - 1));
  end;
  Result := Sum mod 11 mod 10;
end;

function CleanNumber(const Number: string): string;
var
  I: Integer;
  Good: Boolean;
begin
  Result := StringReplace(UpperCase(Number), ' ', '', [rfReplaceAll]);
  Result := StringReplace(Result, '-', '', [rfReplaceAll]);
  Good := Length(Result) = NumberSize;
  for I := 1 to Length(Result) do
    if I <= 4 then
      Good := Good and (Result[I] >= 'A') and (Result[I] <= 'Z')
    else
      Good := Good and (Result[I] >= '0') and (Result[I] <= '9');
  if not Good then
    raise ECargoError.CreateFmt('"%s" is not a container', [Number]);
  if IntToStr(CheckDigitOf(Result)) <> Result[NumberSize] then
    raise ECargoError.CreateFmt('The check digit of %s is wrong', [Number]);
end;

{ MSKU 123456-7 }
function ShownNumber(const Number: string): string;
begin
  Result := Copy(Number, 1, 4) + ' ' + Copy(Number, 5, 6) + '-' + Copy(Number, 11, 1);
end;

end.
