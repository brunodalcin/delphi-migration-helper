unit Token;

interface

function EncodeToken(const Text: string): string;
function DecodeToken(const Token: string): string;

implementation

uses SysUtils;

const
  Key = $5A;

function EncodeToken(const Text: string): string;
var
  Raw: AnsiString;
  I: Integer;
begin
  Result := '';
  Raw := AnsiString(Text);
  for I := 1 to Length(Raw) do
    Result := Result + IntToHex(Ord(Raw[I]) xor Key, 2);
end;

function DecodeToken(const Token: string): string;
var
  Raw: AnsiString;
  I: Integer;
begin
  SetLength(Raw, Length(Token) div 2);
  for I := 1 to Length(Raw) do
    Raw[I] := AnsiChar(StrToInt('$' + Copy(Token, I * 2 - 1, 2)) xor Key);
  Result := string(Raw);
end;

end.
