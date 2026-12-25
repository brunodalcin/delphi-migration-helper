unit PxDirectory;

interface

uses Classes, PxTypes;

type
  { The list of contents, which is at the end of an archive }
  TDirectory = class
  private
    FEntries: array of TEntry;
    FCount: Integer;
    function GetEntry(Index: Integer): TEntry;
  public
    procedure Clear;
    procedure Add(const Entry: TEntry);
    function IndexOf(const Name: string): Integer;
    procedure Save(Stream: TStream);
    procedure Load(Stream: TStream);
    property Count: Integer read FCount;
    property Entries[Index: Integer]: TEntry read GetEntry; default;
  end;

implementation

uses SysUtils;

const
  FirstMark = $314B4150;
  LastMark = $444E4550;
  SealedFlag = 1;

type
  TDirectoryRec = packed record
    Name: array[0..51] of AnsiChar;
    Method: Byte;
    Flags: Byte;
    Size: LongInt;
    PackedSize: LongInt;
    Crc: LongWord;
    Offset: LongInt;
    Stamp: LongInt;
  end;

  TTrailer = packed record
    Start: LongInt;
    Count: LongInt;
    Mark: LongInt;
  end;

procedure TDirectory.Clear;
begin
  FEntries := nil;
  FCount := 0;
end;

function TDirectory.GetEntry(Index: Integer): TEntry;
begin
  if (Index < 0) or (Index >= FCount) then
    raise EPackError.CreateFmt('There is no entry %d', [Index]);
  Result := FEntries[Index];
end;

procedure TDirectory.Add(const Entry: TEntry);
begin
  if IndexOf(Entry.Name) >= 0 then
    raise EPackError.CreateFmt('%s is in the archive already', [Entry.Name]);
  if FCount = Length(FEntries) then
    SetLength(FEntries, FCount * 2 + 8);
  FEntries[FCount] := Entry;
  Inc(FCount);
end;

function TDirectory.IndexOf(const Name: string): Integer;
begin
  for Result := 0 to FCount - 1 do
    if AnsiCompareText(FEntries[Result].Name, Name) = 0 then
      Exit;
  Result := -1;
end;

procedure TDirectory.Save(Stream: TStream);
var
  Rec: TDirectoryRec;
  Trailer: TTrailer;
  Name: AnsiString;
  I: Integer;
begin
  Trailer.Start := Stream.Position;
  Trailer.Count := FCount;
  Trailer.Mark := LastMark;
  for I := 0 to FCount - 1 do
  begin
    FillChar(Rec, SizeOf(Rec), 0);
    Name := Copy(AnsiString(FEntries[I].Name), 1, High(Rec.Name));
    if Name <> '' then
      Move(Name[1], Rec.Name, Length(Name));
    Rec.Method := Ord(FEntries[I].Method);
    if FEntries[I].Sealed then
      Rec.Flags := SealedFlag;
    Rec.Size := FEntries[I].Size;
    Rec.PackedSize := FEntries[I].PackedSize;
    Rec.Crc := FEntries[I].Crc;
    Rec.Offset := FEntries[I].Offset;
    Rec.Stamp := FEntries[I].Stamp;
    Stream.WriteBuffer(Rec, SizeOf(Rec));
  end;
  Stream.WriteBuffer(Trailer, SizeOf(Trailer));
end;

procedure TDirectory.Load(Stream: TStream);
var
  Rec: TDirectoryRec;
  Trailer: TTrailer;
  Entry: TEntry;
  I, Mark: Integer;
begin
  Clear;
  Mark := 0;
  Stream.Position := 0;
  if (Stream.Read(Mark, 4) <> 4) or (Mark <> FirstMark) or (Stream.Size < 16) then
    raise EPackError.Create('This is not an archive');
  Stream.Position := Stream.Size - SizeOf(Trailer);
  Stream.ReadBuffer(Trailer, SizeOf(Trailer));
  if Trailer.Mark <> LastMark then
    raise EPackError.Create('The archive is incomplete');
  Stream.Position := Trailer.Start;
  for I := 1 to Trailer.Count do
  begin
    Stream.ReadBuffer(Rec, SizeOf(Rec));
    if Rec.Method > Ord(High(TPackMethod)) then
      raise EPackError.Create('The archive comes from a newer version');
    Entry.Name := string(PAnsiChar(@Rec.Name));
    Entry.Method := TPackMethod(Rec.Method);
    Entry.Sealed := Rec.Flags and SealedFlag <> 0;
    Entry.Size := Rec.Size;
    Entry.PackedSize := Rec.PackedSize;
    Entry.Crc := Rec.Crc;
    Entry.Offset := Rec.Offset;
    Entry.Stamp := Rec.Stamp;
    Add(Entry);
  end;
end;

end.
