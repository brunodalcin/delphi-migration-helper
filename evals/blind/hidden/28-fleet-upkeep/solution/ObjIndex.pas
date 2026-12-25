unit ObjIndex;

interface

uses FleetModel;

type
  TIndexEntry = packed record
    Id: Integer;
    Position: Integer;
    Item: TFleetObject;        { only while the object is in memory }
  end;

  TFileEntry = packed record
    Id: Integer;
    Position: Integer;
    Reserved: Integer;
  end;

  { Where each object is in the file. The statistics program reads it too. }
  TObjectIndex = class
  private
    FEntries: array of TIndexEntry;
    FCount: Integer;
    function Search(Id: Integer; var Place: Integer): Boolean;
  public
    procedure Clear;
    procedure Add(Item: TFleetObject; Position: Integer);
    function PositionOf(Id: Integer): Integer;
    function ItemOf(Id: Integer): TFleetObject;
    procedure SaveToFile(const FileName: string);
    procedure LoadFromFile(const FileName: string);
    property Count: Integer read FCount;
  end;

implementation

uses SysUtils;

procedure TObjectIndex.Clear;
begin
  FCount := 0;
end;

{ The entries are in the order of the numbers. }
function TObjectIndex.Search(Id: Integer; var Place: Integer): Boolean;
var
  Low, High, Middle: Integer;
begin
  Low := 0;
  High := FCount - 1;
  while Low <= High do
  begin
    Middle := (Low + High) div 2;
    if FEntries[Middle].Id < Id then
      Low := Middle + 1
    else
      High := Middle - 1;
  end;
  Place := Low;
  Result := (Low < FCount) and (FEntries[Low].Id = Id);
end;

procedure TObjectIndex.Add(Item: TFleetObject; Position: Integer);
var
  Place, I: Integer;
begin
  if Search(Item.Id, Place) then
    raise EFleetError.CreateFmt('Number %d used twice', [Item.Id]);
  if FCount = Length(FEntries) then
    SetLength(FEntries, FCount * 2 + 16);
  for I := FCount downto Place + 1 do
    FEntries[I] := FEntries[I - 1];
  FEntries[Place].Id := Item.Id;
  FEntries[Place].Position := Position;
  FEntries[Place].Item := Item;
  Inc(FCount);
end;

function TObjectIndex.PositionOf(Id: Integer): Integer;
var
  Place: Integer;
begin
  if Search(Id, Place) then
    Result := FEntries[Place].Position
  else
    Result := -1;
end;

function TObjectIndex.ItemOf(Id: Integer): TFleetObject;
var
  Place: Integer;
begin
  if Search(Id, Place) then
    Result := FEntries[Place].Item
  else
    Result := nil;
end;

procedure TObjectIndex.SaveToFile(const FileName: string);
var
  F: file;
  I: Integer;
  Entry: TFileEntry;
begin
  AssignFile(F, FileName);
  Rewrite(F, 1);
  try
    for I := 0 to FCount - 1 do
    begin
      Entry.Id := FEntries[I].Id;
      Entry.Position := FEntries[I].Position;
      Entry.Reserved := 0;
      BlockWrite(F, Entry, SizeOf(Entry));
    end;
  finally
    CloseFile(F);
  end;
end;

procedure TObjectIndex.LoadFromFile(const FileName: string);
var
  F: file;
  Entry: TFileEntry;
  I: Integer;
begin
  AssignFile(F, FileName);
  FileMode := fmOpenRead;
  Reset(F, 1);
  try
    FCount := FileSize(F) div SizeOf(TFileEntry);
    SetLength(FEntries, FCount);
    for I := 0 to FCount - 1 do
    begin
      BlockRead(F, Entry, SizeOf(Entry));
      FEntries[I].Id := Entry.Id;
      FEntries[I].Position := Entry.Position;
      FEntries[I].Item := nil;
    end;
  finally
    CloseFile(F);
  end;
end;

end.
