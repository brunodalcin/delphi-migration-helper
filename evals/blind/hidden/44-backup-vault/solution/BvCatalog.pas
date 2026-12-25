unit BvCatalog;

interface

uses BvTypes, BvBinary, Classes;

type
  TCatalog = class
  private
    FEntries: TList;
    function GetCount: Integer;
    function GetEntry(Index: Integer): TEntry;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function Add: TEntry;
    function Find(const Path: string): TEntry;
    procedure Save(Stream: TStream);
    procedure Load(Stream: TStream; Entries: Integer);
    function TotalSize: Int64;
    property Count: Integer read GetCount;
    property Entries[Index: Integer]: TEntry read GetEntry; default;
  end;

implementation

uses SysUtils;

const
  EntryMark = $EE;

constructor TCatalog.Create;
begin
  inherited Create;
  FEntries := TList.Create;
end;

destructor TCatalog.Destroy;
begin
  Clear;
  FEntries.Free;
  inherited Destroy;
end;

procedure TCatalog.Clear;
var
  I: Integer;
begin
  for I := 0 to FEntries.Count - 1 do
    Entries[I].Free;
  FEntries.Clear;
end;

function TCatalog.GetCount: Integer;
begin
  Result := FEntries.Count;
end;

function TCatalog.GetEntry(Index: Integer): TEntry;
begin
  Result := TEntry(FEntries[Index]);
end;

function TCatalog.Add: TEntry;
begin
  Result := TEntry.Create;
  FEntries.Add(Result);
end;

{ The newest one that was not deleted }
function TCatalog.Find(const Path: string): TEntry;
var
  I: Integer;
begin
  Result := nil;
  for I := Count - 1 downto 0 do
    if not Entries[I].Deleted and AnsiSameText(Entries[I].Path, Path) then
    begin
      Result := Entries[I];
      Exit;
    end;
end;

procedure TCatalog.Save(Stream: TStream);
var
  Writer: BvBinary.TBinaryWriter;
  I: Integer;
begin
  Writer := BvBinary.TBinaryWriter.Create(Stream);
  try
    for I := 0 to Count - 1 do
    begin
      Writer.PutByte(EntryMark);
      Writer.PutText(Entries[I].Path);
      Writer.PutLong(Entries[I].Day);
      Writer.PutLong(Entries[I].Size);
      Writer.PutLong(Entries[I].PackedSize);
      Writer.PutCard(Entries[I].Crc);
      Writer.PutByte(Ord(Entries[I].Method));
      Writer.PutLong(Entries[I].Offset);
      Writer.PutByte(Ord(Entries[I].Deleted));
    end;
    Writer.PutLong(Writer.Written);
  finally
    Writer.Free;
  end;
end;

procedure TCatalog.Load(Stream: TStream; Entries: Integer);
var
  Reader: BvBinary.TBinaryReader;
  Entry: TEntry;
  I: Integer;
begin
  Clear;
  Reader := BvBinary.TBinaryReader.Create(Stream);
  try
    for I := 1 to Entries do
    begin
      if Reader.GetByte <> EntryMark then
        raise EVaultError.Create('The catalog is damaged');
      Entry := Add;
      Entry.Path := Reader.GetText;
      Entry.Day := Reader.GetLong;
      Entry.Size := Reader.GetLong;
      Entry.PackedSize := Reader.GetLong;
      Entry.Crc := Reader.GetCard;
      Entry.Method := TPackMethod(Reader.GetByte);
      Entry.Offset := Reader.GetLong;
      Entry.Deleted := Reader.GetByte <> 0;
    end;
  finally
    Reader.Free;
  end;
end;

function TCatalog.TotalSize: Int64;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    if not Entries[I].Deleted then
      Result := Result + Entries[I].Size;
end;

end.
