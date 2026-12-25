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
  I, Bits, Left: Integer;
begin
  Result := '';
  I := 1;
  while I <= Length(Text) do
  begin
    Left := Length(Text) - I + 1;
    Bits := Ord(Text[I]) shl 16;
    if Left > 1 then
      Bits := Bits or Ord(Text[I + 1]) shl 8;
    if Left > 2 then
      Bits := Bits or Ord(Text[I + 2]);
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
begin
  if Length(Data) = 0 then
    Result := ''
  else
    SetString(Result, PChar(@Data[0]), Length(Data));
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
