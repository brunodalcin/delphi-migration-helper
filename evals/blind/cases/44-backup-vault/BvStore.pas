unit BvStore;

interface

uses Classes, BvTypes, BvCatalog;

type
  { The vault: head, data of the files one after the other, catalog }
  TStore = class
  private
    FFile: TFileStream;
    FCatalog: TCatalog;
    FPassword: string;
    FSalt: Cardinal;
    FDataEnd: Integer;
    procedure ReadHead;
    procedure WriteHead;
  public
    constructor Create(const FileName, Password: string; Salt: Cardinal);
    constructor Open(const FileName, Password: string);
    destructor Destroy; override;
    procedure AddData(const Path: string; Day: Integer; Data: TMemoryStream);
    procedure Extract(Entry: TEntry; Dest: TStream);
    procedure Commit;
    { Writes the vault again without the deleted files; returns the bytes that were saved }
    function CompactTo(const FileName: string): Integer;
    property Catalog: TCatalog read FCatalog;
  end;

implementation

uses SysUtils, BvCrc, BvLzss, BvKey;

type
  THead = packed record
    Mark: array[0..3] of Byte;
    Version: Word;
    Flags: Word;
    Salt: Cardinal;
    Check: Cardinal;
    Count: Integer;
    CatalogAt: Integer;
  end;

const
  HeadMark: array[0..3] of Byte = (Ord('B'), Ord('V'), Ord('L'), Ord('T'));
  CurrentVersion = 2;
  HidesData = 1;

constructor TStore.Create(const FileName, Password: string; Salt: Cardinal);
begin
  inherited Create;
  FCatalog := TCatalog.Create;
  FPassword := Password;
  FSalt := Salt;
  FFile := TFileStream.Create(FileName, fmCreate);
  FDataEnd := SizeOf(THead);
  Commit;
end;

constructor TStore.Open(const FileName, Password: string);
begin
  inherited Create;
  FCatalog := TCatalog.Create;
  FPassword := Password;
  FFile := TFileStream.Create(FileName, fmOpenReadWrite or fmShareExclusive);
  ReadHead;
end;

destructor TStore.Destroy;
begin
  FFile.Free;
  FCatalog.Free;
  inherited Destroy;
end;

procedure TStore.ReadHead;
var
  Head: THead;
begin
  if FFile.Read(Head, SizeOf(Head)) <> SizeOf(Head) then
    raise EVaultError.Create('Not a vault');
  if not CompareMem(@Head.Mark, @HeadMark, SizeOf(HeadMark)) or
    (Head.Version <> CurrentVersion) then
    raise EVaultError.Create('Not a vault');
  FSalt := Head.Salt;
  if Head.Check <> PasswordCheck(FPassword, FSalt) then
    raise EWrongPassword.Create('Wrong password');
  FDataEnd := Head.CatalogAt;
  FFile.Position := Head.CatalogAt;
  FCatalog.Load(FFile, Head.Count);
end;

procedure TStore.WriteHead;
var
  Head: THead;
begin
  Move(HeadMark, Head.Mark, SizeOf(HeadMark));
  Head.Version := CurrentVersion;
  Head.Flags := 0;
  if FPassword <> '' then
    Head.Flags := HidesData;
  Head.Salt := FSalt;
  Head.Check := PasswordCheck(FPassword, FSalt);
  Head.Count := FCatalog.Count;
  Head.CatalogAt := FDataEnd;
  FFile.Position := 0;
  FFile.WriteBuffer(Head, SizeOf(Head));
end;

procedure TStore.Commit;
begin
  WriteHead;
  FFile.Position := FDataEnd;
  FCatalog.Save(FFile);
  FFile.Size := FFile.Position;
end;

procedure TStore.AddData(const Path: string; Day: Integer; Data: TMemoryStream);
var
  Entry, Old: TEntry;
  Small: TMemoryStream;
  Cipher: TCipher;
begin
  Old := FCatalog.Find(Path);
  if Old <> nil then
    Old.Deleted := True;
  Small := TMemoryStream.Create;
  try
    Pack(Data, Small);
    Entry := FCatalog.Add;
    Entry.Path := Path;
    Entry.Day := Day;
    Entry.Size := Data.Size;
    Entry.Crc := CrcOfBuffer(Data.Memory, Data.Size);
    Entry.Offset := FDataEnd;
    Entry.Method := mePacked;
    if Small.Size >= Data.Size then
    begin
      Entry.Method := meStored;
      Small.LoadFromStream(Data);
    end;
    Entry.PackedSize := Small.Size;
    if FPassword <> '' then
    begin
      Cipher := TCipher.Create(FPassword, FSalt xor Cardinal(Entry.Offset));
      try
        Cipher.Apply(Small, 0);
      finally
        Cipher.Free;
      end;
    end;
    FFile.Position := FDataEnd;
    FFile.WriteBuffer(Small.Memory^, Small.Size);
    Inc(FDataEnd, Small.Size);
  finally
    Small.Free;
  end;
end;

procedure TStore.Extract(Entry: TEntry; Dest: TStream);
var
  Data, Plain: TMemoryStream;
  Cipher: TCipher;
begin
  Data := TMemoryStream.Create;
  Plain := TMemoryStream.Create;
  try
    FFile.Position := Entry.Offset;
    if Entry.PackedSize > 0 then
      Data.CopyFrom(FFile, Entry.PackedSize);
    if FPassword <> '' then
    begin
      Cipher := TCipher.Create(FPassword, FSalt xor Cardinal(Entry.Offset));
      try
        Cipher.Apply(Data, 0);
      finally
        Cipher.Free;
      end;
    end;
    Data.Position := 0;
    if Entry.Method = mePacked then
      Unpack(Data, Plain, Entry.Size)
    else
      Plain.LoadFromStream(Data);
    if CrcOfStream(Plain) <> Entry.Crc then
      raise EVaultError.CreateFmt('%s is damaged', [Entry.Path]);
    Plain.Position := 0;
    Dest.CopyFrom(Plain, Plain.Size);
  finally
    Plain.Free;
    Data.Free;
  end;
end;

function TStore.CompactTo(const FileName: string): Integer;
var
  Other: TStore;
  Data: TMemoryStream;
  I: Integer;
begin
  Other := TStore.Create(FileName, FPassword, FSalt);
  Data := TMemoryStream.Create;
  try
    for I := 0 to FCatalog.Count - 1 do
      if not FCatalog[I].Deleted then
      begin
        Data.Clear;
        Extract(FCatalog[I], Data);
        Data.Position := 0;
        Other.AddData(FCatalog[I].Path, FCatalog[I].Day, Data);
      end;
    Other.Commit;
    Result := FFile.Size - Other.FFile.Size;
  finally
    Data.Free;
    Other.Free;
  end;
end;

end.
