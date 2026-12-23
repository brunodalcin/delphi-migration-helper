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
  P: PByte;
  I: Integer;
begin
  Result := '';
  P := PByte(PChar(Text));
  for I := 1 to Length(Text) do
  begin
    Result := Result + IntToHex(P^ xor Key, 2);
    Inc(P);
  end;
end;

function DecodeToken(const Token: string): string;
var
  Buf: array[0..255] of Byte;
  I, Count: Integer;
begin
  FillChar(Buf, SizeOf(Buf), 0);
  Count := Length(Token) div 2;
  for I := 0 to Count - 1 do
    Buf[I] := StrToInt('$' + Copy(Token, I * 2 + 1, 2)) xor Key;
  SetString(Result, PChar(@Buf[0]), Count);
end;

end.
