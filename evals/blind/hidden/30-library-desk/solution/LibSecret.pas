unit LibSecret;

interface

{ The remarks about readers are not to be read by who opens the file: two hexadecimal digits
  for each character, mixed with the key and its place. }
function HideText(const Text: string; Key: Integer): string;
function ShowText(const Hidden: string; Key: Integer): string;

implementation

uses SysUtils, LibTypes;

function MaskOf(Key, Index: Integer): Integer;
begin
  Result := (Key * 7 + Index * 13) and $FF;
end;

function HideText(const Text: string; Key: Integer): string;
var
  Raw: AnsiString;
  I: Integer;
begin
  Raw := AnsiString(Text);
  Result := '';
  for I := 1 to Length(Raw) do
    Result := Result + IntToHex(Ord(Raw[I]) xor MaskOf(Key, I), 2);
end;

function ShowText(const Hidden: string; Key: Integer): string;
var
  Raw: AnsiString;
  I, Code: Integer;
begin
  if Odd(Length(Hidden)) then
    raise ELibraryError.Create('Remarks with a wrong size');
  SetLength(Raw, Length(Hidden) div 2);
  for I := 1 to Length(Raw) do
  begin
    Code := StrToIntDef('$' + Copy(Hidden, I * 2 - 1, 2), -1);
    if Code < 0 then
      raise ELibraryError.Create('Remarks with a wrong character');
    Raw[I] := AnsiChar(Code xor MaskOf(Key, I));
  end;
  Result := string(Raw);
end;

end.
