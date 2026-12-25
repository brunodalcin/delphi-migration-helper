unit ScDiploma;

interface

{ The number that is printed on a diploma. Anyone can check it on the page of the ministry;
  the rule is in docs/diploma-number.md }
function DiplomaNumber(SchoolYear, PupilNumber: Integer; const Name: string): string;
function IsGenuine(const Number, Name: string): Boolean;

implementation

uses SysUtils;

const
  Modulus = 65521;

function SealOf(const Text: string): LongWord;
var
  Bytes: PByteArray;
  I: Integer;
  A, B: LongWord;
begin
  A := 1;
  B := 0;
  Bytes := PByteArray(PChar(Text));
  for I := 0 to Length(Text) - 1 do
  begin
    A := (A + Bytes^[I]) mod Modulus;
    B := (B + A) mod Modulus;
  end;
  Result := (B shl 16) or A;
end;

function DiplomaNumber(SchoolYear, PupilNumber: Integer; const Name: string): string;
begin
  Result := Format('%.4d-%.6d', [SchoolYear, PupilNumber]);
  Result := Result + '-' + IntToHex(SealOf(Result + Trim(Name)), 8);
end;

function IsGenuine(const Number, Name: string): Boolean;
var
  SchoolYear, PupilNumber: Integer;
begin
  Result := False;
  if (Length(Number) <> 20) or (Number[5] <> '-') or (Number[12] <> '-') then
    Exit;
  SchoolYear := StrToIntDef(Copy(Number, 1, 4), -1);
  PupilNumber := StrToIntDef(Copy(Number, 6, 6), -1);
  if (SchoolYear < 0) or (PupilNumber < 0) then
    Exit;
  Result := DiplomaNumber(SchoolYear, PupilNumber, Name) = UpperCase(Number);
end;

end.
