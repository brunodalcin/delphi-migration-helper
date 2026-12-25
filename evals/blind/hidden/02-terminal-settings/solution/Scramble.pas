unit Scramble;

interface

function HideText(const Text: string): string;
function ShowText(const Hidden: string): string;

implementation

uses SysUtils;

const
  Key: array[0..6] of Byte = ($5A, $13, $C7, $2E, $91, $64, $0B);

function HideText(const Text: string): string;
var
  I: Integer;
  Raw: AnsiString;
begin
  Result := '';
  Raw := AnsiString(Text);
  for I := 1 to Length(Raw) do
    Result := Result + IntToHex(Ord(Raw[I]) xor Key[(I - 1) mod Length(Key)], 2);
end;

function ShowText(const Hidden: string): string;
var
  I: Integer;
  Raw: AnsiString;
begin
  SetLength(Raw, Length(Hidden) div 2);
  for I := 1 to Length(Raw) do
    Raw[I] := AnsiChar(StrToInt('$' + Copy(Hidden, I * 2 - 1, 2)) xor
      Key[(I - 1) mod Length(Key)]);
  Result := string(Raw);
end;

end.
