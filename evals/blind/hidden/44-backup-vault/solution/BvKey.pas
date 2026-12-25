unit BvKey;

interface

uses Classes;

type
  { Hides the data with a stream of bytes that starts from the password }
  TCipher = class
  private
    FState: array[0..255] of Byte;
    FI, FJ: Byte;
    procedure Swap(A, B: Byte);
    function NextByte: Byte;
  public
    constructor Create(const Password: string; Salt: Cardinal);
    procedure Apply(Stream: TMemoryStream; First: Integer);
  end;

function PasswordCheck(const Password: string; Salt: Cardinal): Cardinal;

implementation

uses SysUtils;

const
  KeySize = 16;
  Skipped = 256;

type
  TKey = array[0..KeySize - 1] of Byte;

{ A password longer than the key is folded over it }
function KeyOf(const Password: string; Salt: Cardinal): TKey;
var
  Bytes: AnsiString;
  P: PByte;
  I: Integer;
begin
  Bytes := AnsiString(Password);
  for I := 0 to KeySize - 1 do
    Result[I] := I * 17;
  P := Pointer(Bytes);
  for I := 0 to Length(Bytes) - 1 do
  begin
    Result[I mod KeySize] := (Result[I mod KeySize] + P^ * 3) and $FF;
    Inc(P);
  end;
  for I := 0 to 3 do
    Result[I] := Result[I] xor Byte(Salt shr (I * 8));
end;

constructor TCipher.Create(const Password: string; Salt: Cardinal);
var
  Key: TKey;
  I: Integer;
  J: Byte;
begin
  inherited Create;
  Key := KeyOf(Password, Salt);
  for I := 0 to 255 do
    FState[I] := I;
  J := 0;
  for I := 0 to 255 do
  begin
    J := Byte(J + FState[I] + Key[I mod KeySize]);
    Swap(I, J);
  end;
  for I := 1 to Skipped do
    NextByte;
end;

procedure TCipher.Swap(A, B: Byte);
var
  Saved: Byte;
begin
  Saved := FState[A];
  FState[A] := FState[B];
  FState[B] := Saved;
end;

function TCipher.NextByte: Byte;
begin
  FI := Byte(FI + 1);
  FJ := Byte(FJ + FState[FI]);
  Swap(FI, FJ);
  Result := FState[Byte(FState[FI] + FState[FJ])];
end;

procedure TCipher.Apply(Stream: TMemoryStream; First: Integer);
var
  P: PByteArray;
  I: Integer;
begin
  P := Stream.Memory;
  for I := First to Stream.Size - 1 do
    P^[I] := P^[I] xor NextByte;
end;

function PasswordCheck(const Password: string; Salt: Cardinal): Cardinal;
var
  Key: TKey;
  I: Integer;
begin
  Key := KeyOf(Password, Salt);
  Result := Salt;
  for I := 0 to KeySize - 1 do
    Result := ((Result and $7FFFFFF) shl 5 or Result shr 27) xor Key[I];
end;

end.
