unit PxCipher;

interface

uses Classes;

type
  { Mixes data with a stream of bytes that comes from the password. The same call brings the
    data back. }
  TCipher = class
  private
    FState: array[Byte] of Byte;
    FI, FJ: Byte;
    function NextByte: Byte;
  public
    constructor Create(const Password: string; Salt: LongWord);
    procedure Apply(Stream: TCustomMemoryStream);
  end;

implementation

uses PxTypes;

const
  KeySize = 16;

type
  TKey = packed record
    Text: array[0..KeySize - 1] of Byte;
    Salt: LongWord;
  end;

procedure MakeKey(const Password: string; Salt: LongWord; var Key: TKey);
var
  Bytes: AnsiString;
  Count: Integer;
begin
  if Password = '' then
    raise EPackError.Create('The archive needs a password');
  FillChar(Key, SizeOf(Key), 0);
  Bytes := AnsiString(Password);
  Count := Length(Bytes);
  if Count > KeySize then
    Count := KeySize;
  Move(Bytes[1], Key.Text, Count);
  Key.Salt := Salt;
end;

constructor TCipher.Create(const Password: string; Salt: LongWord);
var
  Key: TKey;
  Bytes: array[0..SizeOf(TKey) - 1] of Byte absolute Key;
  I: Integer;
  J, Swap: Byte;
begin
  inherited Create;
  MakeKey(Password, Salt, Key);
  for I := 0 to 255 do
    FState[I] := I;
  J := 0;
  for I := 0 to 255 do
  begin
    J := (J + FState[I] + Bytes[I mod SizeOf(TKey)]) and $FF;
    Swap := FState[I];
    FState[I] := FState[J];
    FState[J] := Swap;
  end;
end;

function TCipher.NextByte: Byte;
var
  Swap: Byte;
begin
  FI := (FI + 1) and $FF;
  FJ := (FJ + FState[FI]) and $FF;
  Swap := FState[FI];
  FState[FI] := FState[FJ];
  FState[FJ] := Swap;
  Result := FState[(FState[FI] + FState[FJ]) and $FF];
end;

procedure TCipher.Apply(Stream: TCustomMemoryStream);
var
  P: ^Byte;
  I: Integer;
begin
  P := Stream.Memory;
  for I := 1 to Stream.Size do
  begin
    P^ := P^ xor NextByte;
    Inc(P);
  end;
end;

end.
