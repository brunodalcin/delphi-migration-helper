unit CheckedStream;

interface

uses Classes;

type
  { Memory stream that keeps the Adler-32 of everything written to it. }
  TCheckedStream = class(TMemoryStream)
  private
    FSum: LongWord;
  public
    constructor Create;
    function Write(const Buffer; Count: Longint): Longint; override;
    property Sum: LongWord read FSum;
  end;

implementation

type
  PByteItem = ^Byte;

function UpdateAdler(Sum: LongWord; Data: Pointer; Size: Integer): LongWord;
var
  Low, High: LongWord;
  P: PByteItem;
  I: Integer;
begin
  Low := Sum and $FFFF;
  High := Sum shr 16;
  P := Data;
  for I := 1 to Size do
  begin
    Low := (Low + P^) mod 65521;
    High := (High + Low) mod 65521;
    Inc(P);
  end;
  Result := (High shl 16) or Low;
end;

constructor TCheckedStream.Create;
begin
  inherited Create;
  FSum := 1;
end;

function TCheckedStream.Write(const Buffer; Count: Longint): Longint;
begin
  Result := inherited Write(Buffer, Count);
  FSum := UpdateAdler(FSum, @Buffer, Result);
end;

end.
