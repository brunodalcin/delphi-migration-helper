unit BvBinary;

interface

uses Classes;

type
  TBinaryWriter = class
  private
    FStream: TStream;
    FWritten: Integer;
  public
    constructor Create(Stream: TStream);
    procedure PutByte(Value: Byte);
    procedure PutLong(Value: Integer);
    procedure PutCard(Value: Cardinal);
    procedure PutText(const Value: string);
    property Written: Integer read FWritten;
  end;

  TBinaryReader = class
  private
    FStream: TStream;
    procedure Take(var Buffer; Count: Integer);
  public
    constructor Create(Stream: TStream);
    function GetByte: Byte;
    function GetLong: Integer;
    function GetCard: Cardinal;
    function GetText: string;
  end;

implementation

uses BvTypes;

const
  LongestText = 1024;

constructor TBinaryWriter.Create(Stream: TStream);
begin
  inherited Create;
  FStream := Stream;
end;

procedure TBinaryWriter.PutByte(Value: Byte);
begin
  FStream.WriteBuffer(Value, SizeOf(Value));
  Inc(FWritten, SizeOf(Value));
end;

procedure TBinaryWriter.PutLong(Value: Integer);
begin
  FStream.WriteBuffer(Value, SizeOf(Value));
  Inc(FWritten, SizeOf(Value));
end;

procedure TBinaryWriter.PutCard(Value: Cardinal);
begin
  FStream.WriteBuffer(Value, SizeOf(Value));
  Inc(FWritten, SizeOf(Value));
end;

procedure TBinaryWriter.PutText(const Value: string);
var
  Bytes: AnsiString;
begin
  Bytes := AnsiString(Value);
  PutLong(Length(Bytes));
  FStream.WriteBuffer(Pointer(Bytes)^, Length(Bytes));
  Inc(FWritten, Length(Bytes));
end;

constructor TBinaryReader.Create(Stream: TStream);
begin
  inherited Create;
  FStream := Stream;
end;

procedure TBinaryReader.Take(var Buffer; Count: Integer);
begin
  if FStream.Read(Buffer, Count) <> Count then
    raise EVaultError.Create('The vault ends too early');
end;

function TBinaryReader.GetByte: Byte;
begin
  Take(Result, SizeOf(Result));
end;

function TBinaryReader.GetLong: Integer;
begin
  Take(Result, SizeOf(Result));
end;

function TBinaryReader.GetCard: Cardinal;
begin
  Take(Result, SizeOf(Result));
end;

function TBinaryReader.GetText: string;
var
  Size: Integer;
  Bytes: AnsiString;
begin
  Size := GetLong;
  if (Size < 0) or (Size > LongestText) then
    raise EVaultError.Create('The vault is damaged');
  SetLength(Bytes, Size);
  if Size > 0 then
    Take(Bytes[1], Size);
  Result := string(Bytes);
end;

end.
