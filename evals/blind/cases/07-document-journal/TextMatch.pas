unit TextMatch;

interface

function StartsWith(const Text, Start: string): Boolean;
function TextKey(const Text: string): Cardinal;

implementation

uses SysUtils;

function StartsWith(const Text, Start: string): Boolean;
begin
  Result := (Length(Text) >= Length(Start)) and
    CompareMem(PChar(Text), PChar(Start), Length(Start));
end;

function TextKey(const Text: string): Cardinal;
var
  Data: PByteArray;
  I: Integer;
begin
  Data := Pointer(Text);
  Result := 0;
  for I := 0 to Length(Text) - 1 do
    Result := ((Result shl 4) and $0FFFFFF0) xor (Result shr 24) xor Data^[I];
end;

end.
