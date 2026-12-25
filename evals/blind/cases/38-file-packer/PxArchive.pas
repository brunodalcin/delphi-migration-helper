unit PxArchive;

interface

uses Classes, PxTypes, PxDirectory;

type
  TArchive = class
  private
    FFile: TFileStream;
    FPassword: string;
    FWriting: Boolean;
    FDirectory: TDirectory;
    procedure Seal(Data: TCustomMemoryStream; Salt: LongWord);
  public
    constructor Create(const FileName, Password: string; Writing: Boolean);
    destructor Destroy; override;
    procedure Finish;
    procedure Pack(const Name: string; Source: TCustomMemoryStream; Stamp: Integer);
    procedure Unpack(Index: Integer; Target: TMemoryStream);
    property Directory: TDirectory read FDirectory;
  end;

implementation

uses SysUtils, PxCrc, PxHuff, PxPairs, PxCipher, PxNames;

const
  FirstMark: LongInt = $314B4150;

constructor TArchive.Create(const FileName, Password: string; Writing: Boolean);
begin
  inherited Create;
  FDirectory := TDirectory.Create;
  FPassword := Password;
  FWriting := Writing;
  if Writing then
  begin
    FFile := TFileStream.Create(FileName, fmCreate);
    FFile.WriteBuffer(FirstMark, SizeOf(FirstMark));
  end
  else
  begin
    FFile := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
    FDirectory.Load(FFile);
  end;
end;

destructor TArchive.Destroy;
begin
  FFile.Free;
  FDirectory.Free;
  inherited Destroy;
end;

procedure TArchive.Finish;
begin
  if FWriting then
    FDirectory.Save(FFile);
end;

procedure TArchive.Seal(Data: TCustomMemoryStream; Salt: LongWord);
var
  Cipher: TCipher;
begin
  Cipher := TCipher.Create(FPassword, Salt);
  try
    Cipher.Apply(Data);
  finally
    Cipher.Free;
  end;
end;

{ Tries every method and keeps the shortest result; the simpler method wins a draw. }
procedure TArchive.Pack(const Name: string; Source: TCustomMemoryStream; Stamp: Integer);
var
  Results: array[TPackMethod] of TMemoryStream;
  Method: TPackMethod;
  Entry: TEntry;
begin
  if not FWriting then
    raise EPackError.Create('The archive is open for reading');
  Entry.Name := CleanName(Name);
  Entry.Size := Source.Size;
  Entry.Crc := CrcOfStream(Source);
  Entry.Stamp := Stamp;
  Entry.Method := pmStore;
  Entry.Sealed := FPassword <> '';
  Entry.Offset := FFile.Position;
  FillChar(Results, SizeOf(Results), 0);
  try
    for Method := Low(TPackMethod) to High(TPackMethod) do
      Results[Method] := TMemoryStream.Create;
    if Source.Size > 0 then
    begin
      Results[pmStore].WriteBuffer(Source.Memory^, Source.Size);
      PackPairs(Source, Results[pmPairs]);
      PackTree(Source, Results[pmTree]);
      for Method := pmPairs to High(TPackMethod) do
        if Results[Method].Size < Results[Entry.Method].Size then
          Entry.Method := Method;
    end;
    Entry.PackedSize := Results[Entry.Method].Size;
    if Entry.Sealed then
      Seal(Results[Entry.Method], Entry.Crc);
    FDirectory.Add(Entry);
    FFile.CopyFrom(Results[Entry.Method], 0);
  finally
    for Method := Low(TPackMethod) to High(TPackMethod) do
      Results[Method].Free;
  end;
end;

procedure TArchive.Unpack(Index: Integer; Target: TMemoryStream);
var
  Data: TMemoryStream;
  Entry: TEntry;
begin
  if FWriting then
    raise EPackError.Create('The archive is open for writing');
  Entry := FDirectory[Index];
  Target.Clear;
  if Entry.Size = 0 then
    Exit;
  Data := TMemoryStream.Create;
  try
    FFile.Position := Entry.Offset;
    Data.CopyFrom(FFile, Entry.PackedSize);
    if Entry.Sealed then
      Seal(Data, Entry.Crc);
    Data.Position := 0;
    case Entry.Method of
      pmStore: Target.CopyFrom(Data, 0);
      pmPairs: UnpackPairs(Data, Target, Entry.Size);
      pmTree: UnpackTree(Data, Target, Entry.Size);
    end;
  finally
    Data.Free;
  end;
  if (Target.Size <> Entry.Size) or (CrcOfStream(Target) <> Entry.Crc) then
    raise EPackError.CreateFmt('%s is damaged, or the password is wrong', [Entry.Name]);
end;

end.
