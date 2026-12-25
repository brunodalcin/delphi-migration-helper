unit PxBits;

interface

uses Classes;

type
  { Bits in a stream; the first bit is the highest one of the first byte. }
  TBitWriter = class
  private
    FStream: TStream;
    FByte: Byte;
    FFilled: Integer;
  public
    constructor Create(AStream: TStream);
    procedure Put(Bit: Boolean);
    { The rest of the last byte is filled up with zeros. }
    procedure Flush;
  end;

  TBitReader = class
  private
    FStream: TStream;
    FByte: Byte;
    FLeft: Integer;
  public
    constructor Create(AStream: TStream);
    function Get: Boolean;
  end;

implementation

uses PxTypes;

constructor TBitWriter.Create(AStream: TStream);
begin
  inherited Create;
  FStream := AStream;
end;

procedure TBitWriter.Put(Bit: Boolean);
begin
  FByte := FByte shl 1;
  if Bit then
    FByte := FByte or 1;
  Inc(FFilled);
  if FFilled = 8 then
  begin
    FStream.WriteBuffer(FByte, 1);
    FByte := 0;
    FFilled := 0;
  end;
end;

procedure TBitWriter.Flush;
begin
  while FFilled > 0 do
    Put(False);
end;

constructor TBitReader.Create(AStream: TStream);
begin
  inherited Create;
  FStream := AStream;
end;

function TBitReader.Get: Boolean;
begin
  if FLeft = 0 then
  begin
    if FStream.Read(FByte, 1) <> 1 then
      raise EPackError.Create('The packed data ends too early');
    FLeft := 8;
  end;
  Result := FByte and $80 <> 0;
  FByte := (FByte and $7F) shl 1;
  Dec(FLeft);
end;

end.
