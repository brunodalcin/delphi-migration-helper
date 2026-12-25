unit FilePacker;

interface

{ One archive is open at a time. An empty password leaves the data open. }
procedure CreateArchive(const FileName, Password: string);
procedure OpenArchive(const FileName, Password: string);
procedure CloseArchive;
procedure AddFile(const Name, SourceFile: string; Stamp: TDateTime);
procedure AddText(const Name, Text: string; Stamp: TDateTime);
function EntryCount: Integer;
{ One line for each entry that fits the mask: name, size, packed size, method, day }
function EntryList(const Mask: string): string;
function ReadText(const Name: string): string;
procedure ExtractEntry(const Name, TargetFile: string);
{ Returns the number of entries that cannot be read. }
function DamagedCount: Integer;

implementation

uses SysUtils, Classes, PxTypes, PxNames, PxText, PxDirectory, PxArchive;

var
  Archive: TArchive;

procedure NeedArchive;
begin
  if Archive = nil then
    raise EPackError.Create('No archive is open');
end;

procedure CloseArchive;
begin
  if Archive = nil then
    Exit;
  try
    Archive.Finish;
  finally
    FreeAndNil(Archive);
  end;
end;

procedure CreateArchive(const FileName, Password: string);
begin
  CloseArchive;
  Archive := TArchive.Create(FileName, Password, True);
end;

procedure OpenArchive(const FileName, Password: string);
begin
  CloseArchive;
  Archive := TArchive.Create(FileName, Password, False);
end;

procedure AddFile(const Name, SourceFile: string; Stamp: TDateTime);
var
  Data: TMemoryStream;
begin
  NeedArchive;
  Data := TMemoryStream.Create;
  try
    Data.LoadFromFile(SourceFile);
    Archive.Pack(Name, Data, DateTimeToFileDate(Stamp));
  finally
    Data.Free;
  end;
end;

procedure AddText(const Name, Text: string; Stamp: TDateTime);
var
  Data: TMemoryStream;
begin
  NeedArchive;
  Data := TMemoryStream.Create;
  try
    TextToStream(Text, Data);
    Archive.Pack(Name, Data, DateTimeToFileDate(Stamp));
  finally
    Data.Free;
  end;
end;

function EntryCount: Integer;
begin
  NeedArchive;
  Result := Archive.Directory.Count;
end;

function DayOf(Stamp: Integer): string;
var
  Year, Month, Day: Word;
begin
  DecodeDate(FileDateToDateTime(Stamp), Year, Month, Day);
  Result := Format('%.4d-%.2d-%.2d', [Year, Month, Day]);
end;

function EntryList(const Mask: string): string;
var
  I: Integer;
  Entry: TEntry;
begin
  NeedArchive;
  Result := '';
  for I := 0 to Archive.Directory.Count - 1 do
  begin
    Entry := Archive.Directory[I];
    if NameMatches(Entry.Name, Mask) then
      Result := Result + PadRight(Entry.Name, 24) + PadLeft(IntToStr(Entry.Size), 8) +
        PadLeft(IntToStr(Entry.PackedSize), 8) + '  ' + PadRight(MethodNames[Entry.Method], 6) +
        DayOf(Entry.Stamp) + #13#10;
  end;
end;

procedure Fetch(const Name: string; Target: TMemoryStream);
var
  Index: Integer;
begin
  NeedArchive;
  Index := Archive.Directory.IndexOf(CleanName(Name));
  if Index < 0 then
    raise EPackError.CreateFmt('%s is not in the archive', [Name]);
  Archive.Unpack(Index, Target);
end;

function ReadText(const Name: string): string;
var
  Data: TMemoryStream;
begin
  Data := TMemoryStream.Create;
  try
    Fetch(Name, Data);
    Result := StreamToText(Data);
  finally
    Data.Free;
  end;
end;

procedure ExtractEntry(const Name, TargetFile: string);
var
  Data: TMemoryStream;
begin
  Data := TMemoryStream.Create;
  try
    Fetch(Name, Data);
    Data.SaveToFile(TargetFile);
  finally
    Data.Free;
  end;
end;

function DamagedCount: Integer;
var
  Data: TMemoryStream;
  I: Integer;
begin
  NeedArchive;
  Result := 0;
  Data := TMemoryStream.Create;
  try
    for I := 0 to Archive.Directory.Count - 1 do
      try
        Archive.Unpack(I, Data);
      except
        on Exception do
          Inc(Result);
      end;
  finally
    Data.Free;
  end;
end;

initialization

finalization
  CloseArchive;

end.
