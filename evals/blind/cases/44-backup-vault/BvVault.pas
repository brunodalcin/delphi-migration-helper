unit BvVault;

interface

{ Days are written as yyyy-mm-dd }
procedure CreateVault(const FileName, Password: string; Salt: Cardinal);
procedure OpenVault(const FileName, Password: string);
procedure CloseVault;
procedure AddFile(const FileName, Path, Day: string);
procedure RestoreFile(const Path, FileName: string);
{ Restores into a folder that exists, without the folders of the paths; returns how many }
function RestoreAll(const Masks, Folder: string): Integer;
function RemoveFiles(const Masks: string): Integer;
function FileCount: Integer;
function HasFile(const Path: string): Boolean;
function DayOfFile(const Path: string): string;
function TotalSize: Int64;
function ListText(const Masks: string): string;
{ True when every file can be restored }
function TestVault: Boolean;
function ApplyRules(const RulesFile, Today: string): Integer;
function CompactVault(const FileName: string): Integer;

implementation

uses SysUtils, Classes, BvTypes, BvCatalog, BvStore, BvMask, BvReport, BvRules;

var
  Store: TStore;

procedure NeedOpen;
begin
  if Store = nil then
    raise EVaultError.Create('No vault is open');
end;

procedure CloseVault;
begin
  FreeAndNil(Store);
end;

procedure CreateVault(const FileName, Password: string; Salt: Cardinal);
begin
  CloseVault;
  Store := TStore.Create(FileName, Password, Salt);
end;

procedure OpenVault(const FileName, Password: string);
begin
  CloseVault;
  Store := TStore.Open(FileName, Password);
end;

function NeedEntry(const Path: string): TEntry;
begin
  NeedOpen;
  Result := Store.Catalog.Find(CleanPath(Path));
  if Result = nil then
    raise EVaultError.CreateFmt('%s is not in the vault', [Path]);
end;

procedure AddFile(const FileName, Path, Day: string);
var
  Data: TMemoryStream;
begin
  NeedOpen;
  Data := TMemoryStream.Create;
  try
    Data.LoadFromFile(FileName);
    Store.AddData(CleanPath(Path), DayNumber(Day), Data);
    Store.Commit;
  finally
    Data.Free;
  end;
end;

procedure ExtractTo(Entry: TEntry; const FileName: string);
var
  F: TFileStream;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    Store.Extract(Entry, F);
  finally
    F.Free;
  end;
end;

procedure RestoreFile(const Path, FileName: string);
begin
  ExtractTo(NeedEntry(Path), FileName);
end;

function RestoreAll(const Masks, Folder: string): Integer;
var
  I: Integer;
  Entry: TEntry;
begin
  NeedOpen;
  Result := 0;
  for I := 0 to Store.Catalog.Count - 1 do
  begin
    Entry := Store.Catalog[I];
    if Entry.Deleted or not FitsOne(Entry.Path, Masks) then
      Continue;
    ExtractTo(Entry, IncludeTrailingPathDelimiter(Folder) + ExtractFileName(Entry.Path));
    Inc(Result);
  end;
end;

function RemoveFiles(const Masks: string): Integer;
var
  I: Integer;
begin
  NeedOpen;
  Result := 0;
  for I := 0 to Store.Catalog.Count - 1 do
    if not Store.Catalog[I].Deleted and FitsOne(Store.Catalog[I].Path, Masks) then
    begin
      Store.Catalog[I].Deleted := True;
      Inc(Result);
    end;
  Store.Commit;
end;

function FileCount: Integer;
var
  I: Integer;
begin
  NeedOpen;
  Result := 0;
  for I := 0 to Store.Catalog.Count - 1 do
    if not Store.Catalog[I].Deleted then
      Inc(Result);
end;

function HasFile(const Path: string): Boolean;
begin
  NeedOpen;
  Result := Store.Catalog.Find(CleanPath(Path)) <> nil;
end;

function DayOfFile(const Path: string): string;
begin
  Result := DayText(NeedEntry(Path).Day);
end;

function TotalSize: Int64;
begin
  NeedOpen;
  Result := Store.Catalog.TotalSize;
end;

function ListText(const Masks: string): string;
begin
  NeedOpen;
  Result := CatalogText(Store.Catalog, Masks);
end;

function TestVault: Boolean;
var
  I: Integer;
  Data: TMemoryStream;
begin
  NeedOpen;
  Result := True;
  Data := TMemoryStream.Create;
  try
    for I := 0 to Store.Catalog.Count - 1 do
    begin
      if Store.Catalog[I].Deleted then
        Continue;
      Data.Clear;
      try
        Store.Extract(Store.Catalog[I], Data);
      except
        on EVaultError do
          Result := False;
        on EStreamError do
          Result := False;
      end;
    end;
  finally
    Data.Free;
  end;
end;

function ApplyRules(const RulesFile, Today: string): Integer;
var
  Rules: TRules;
begin
  NeedOpen;
  Rules := TRules.Create;
  try
    Rules.LoadFromFile(RulesFile);
    Result := Rules.Apply(Store.Catalog, DayNumber(Today));
    Store.Commit;
  finally
    Rules.Free;
  end;
end;

function CompactVault(const FileName: string): Integer;
begin
  NeedOpen;
  Result := Store.CompactTo(FileName);
end;

initialization

finalization
  CloseVault;

end.
