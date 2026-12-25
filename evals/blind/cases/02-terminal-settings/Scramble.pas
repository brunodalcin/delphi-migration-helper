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
begin
  Result := '';
  for I := 1 to Length(Text) do
    Result := Result + IntToHex(Ord(Text[I]) xor Key[(I - 1) mod Length(Key)], 2);
end;

function ShowText(const Hidden: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Hidden) div 2 do
    Result := Result + Chr(StrToInt('$' + Copy(Hidden, I * 2 - 1, 2)) xor
      Key[(I - 1) mod Length(Key)]);
end;

end.
