unit BxStream;

interface

uses Classes;

type
  { Plain values in a binary file: numbers with the lowest byte first, texts with their size in
    two bytes before them }
  TBinaryWriter = class
  private
    FStream: TStream;
  public
    constructor Create(AStream: TStream);
    procedure PutLong(Value: LongInt);
    procedure PutWord(Value: Word);
    procedure PutByte(Value: Byte);
    procedure PutText(const Text: string);
  end;

  TBinaryReader = class
  private
    FStream: TStream;
  public
    constructor Create(AStream: TStream);
    function GetLong: LongInt;
    function GetWord: Word;
    function GetByte: Byte;
    function GetText: string;
    function Finished: Boolean;
  end;

implementation

uses SysUtils, BxTypes;

constructor TBinaryWriter.Create(AStream: TStream);
begin
  inherited Create;
  FStream := AStream;
end;

procedure TBinaryWriter.PutLong(Value: LongInt);
begin
  FStream.WriteBuffer(Value, SizeOf(Value));
end;

procedure TBinaryWriter.PutWord(Value: Word);
begin
  FStream.WriteBuffer(Value, SizeOf(Value));
end;

procedure TBinaryWriter.PutByte(Value: Byte);
begin
  FStream.WriteBuffer(Value, SizeOf(Value));
end;

procedure TBinaryWriter.PutText(const Text: string);
begin
  if Length(Text) > High(Word) then
    raise EBoxError.Create('The text is too long for the file');
  PutWord(Length(Text));
  if Text <> '' then
    FStream.WriteBuffer(Text[1], Length(Text));
end;

constructor TBinaryReader.Create(AStream: TStream);
begin
  inherited Create;
  FStream := AStream;
end;

function TBinaryReader.GetLong: LongInt;
begin
  FStream.ReadBuffer(Result, SizeOf(Result));
end;

function TBinaryReader.GetWord: Word;
begin
  FStream.ReadBuffer(Result, SizeOf(Result));
end;

function TBinaryReader.GetByte: Byte;
begin
  FStream.ReadBuffer(Result, SizeOf(Result));
end;

function TBinaryReader.GetText: string;
begin
  SetLength(Result, GetWord);
  if Result <> '' then
    FStream.ReadBuffer(Result[1], Length(Result));
end;

function TBinaryReader.Finished: Boolean;
begin
  Result := FStream.Position >= FStream.Size;
end;

end.
