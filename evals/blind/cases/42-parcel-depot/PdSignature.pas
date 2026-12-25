unit PdSignature;

interface

uses Classes;

{ The terminal gives the pen strokes as bytes, the archive keeps them as hexadecimal text }
function ReadSignature(Stream: TStream; Size: Integer): string;
function StrokeCount(const Signature: string): Integer;
function SignatureKey(const Signature: string): Cardinal;

implementation

uses SysUtils;

const
  PenUp = 255;

function ReadSignature(Stream: TStream; Size: Integer): string;
var
  Buffer: TStringStream;
  Bytes: string;
  I: Integer;
begin
  Buffer := TStringStream.Create('');
  try
    if Size > 0 then
      Buffer.CopyFrom(Stream, Size);
    Bytes := Buffer.DataString;
  finally
    Buffer.Free;
  end;
  Result := '';
  for I := 1 to Length(Bytes) do
    Result := Result + IntToHex(Ord(Bytes[I]), 2);
end;

function StrokeCount(const Signature: string): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 1 to Length(Signature) div 2 do
    if StrToInt('$' + Copy(Signature, I * 2 - 1, 2)) = PenUp then
      Inc(Result);
end;

function SignatureKey(const Signature: string): Cardinal;
var
  I: Integer;
begin
  Result := 5381;
  for I := 1 to Length(Signature) do
    Result := (Result and $3FFFFFF) * 33 + Cardinal(Ord(Signature[I]));
end;

end.
