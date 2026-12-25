unit EdiBase64;

interface

uses SysUtils, EdiTypes;

function EncodeText(const Text: string): string;
function DecodeBytes(const Encoded: string): TBytes;
function BytesToText(const Data: TBytes): string;
function SumOfBytes(const Data: TBytes): Integer;

implementation

const
  Alphabet: string = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';

function EncodeText(const Text: string): string;
var
  Raw: AnsiString;
  I, Bits, Left: Integer;
begin
  Result := '';
  Raw := AnsiString(Text);
  I := 1;
  while I <= Length(Raw) do
  begin
    Left := Length(Raw) - I + 1;
    Bits := Ord(Raw[I]) shl 16;
    if Left > 1 then
      Bits := Bits or Ord(Raw[I + 1]) shl 8;
    if Left > 2 then
      Bits := Bits or Ord(Raw[I + 2]);
    Result := Result + Alphabet[Bits shr 18 + 1] + Alphabet[Bits shr 12 and 63 + 1];
    if Left > 1 then
      Result := Result + Alphabet[Bits shr 6 and 63 + 1]
    else
      Result := Result + '=';
    if Left > 2 then
      Result := Result + Alphabet[Bits and 63 + 1]
    else
      Result := Result + '=';
    Inc(I, 3);
  end;
end;

function DecodeBytes(const Encoded: string): TBytes;
var
  I, Position, Bits, Held, Count: Integer;
begin
  SetLength(Result, Length(Encoded) div 4 * 3 + 3);
  Bits := 0;
  Held := 0;
  Count := 0;
  for I := 1 to Length(Encoded) do
  begin
    if Encoded[I] = '=' then
      Break;
    Position := Pos(Encoded[I], Alphabet);
    if Position = 0 then
      if Encoded[I] <= ' ' then
        Continue
      else
        EdiFail('Character "%s" is not Base64', [string(Encoded[I])]);
    Bits := Bits shl 6 or (Position - 1);
    Inc(Held, 6);
    if Held >= 8 then
    begin
      Dec(Held, 8);
      Result[Count] := Bits shr Held and $FF;
      Bits := Bits and (1 shl Held - 1);
      Inc(Count);
    end;
  end;
  SetLength(Result, Count);
end;

function BytesToText(const Data: TBytes): string;
var
  Raw: AnsiString;
begin
  Result := '';
  if Length(Data) = 0 then
    Exit;
  SetString(Raw, PAnsiChar(@Data[0]), Length(Data));
  Result := string(Raw);
end;

function SumOfBytes(const Data: TBytes): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Data) do
    Result := (Result * 3 + Data[I]) and $FFFFFF;
end;

end.
