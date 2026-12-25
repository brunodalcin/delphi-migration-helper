unit FleetStore;

interface

uses Classes, FleetModel, ObjIndex;

type
  TFleetStore = class
  private
    FItems: TList;
    FIndex: TObjectIndex;
    FLastId: Integer;
    function GetCount: Integer;
    function GetItem(Position: Integer): TFleetObject;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function NextId: Integer;
    procedure Add(Item: TFleetObject);
    function VehicleOfPlate(const Plate: string): TVehicle;
    function LastService(Vehicle: TVehicle; Kind: TServiceKind): TService;
    procedure SaveTo(const FileName: string);
    procedure LoadFrom(const FileName: string);
    property Count: Integer read GetCount;
    property Items[Position: Integer]: TFleetObject read GetItem; default;
  end;

{ Reads only one object of a file, through the index }
function ReadOneObject(const FileName: string; Id: Integer): TFleetObject;
function IndexName(const FileName: string): string;

implementation

uses SysUtils, ObjFile, FleetSeal;

const
  Header = 'FLEET 2'#13#10;
  SealWord = 'seal ';
  SealLength = 15;           { the word, eight digits and the end of the line }

function IndexName(const FileName: string): string;
begin
  Result := ChangeFileExt(FileName, '.idx');
end;

procedure WriteWhole(const FileName, Text: string);
var
  F: TextFile;
begin
  AssignFile(F, FileName);
  Rewrite(F);
  try
    Write(F, Text);
  finally
    CloseFile(F);
  end;
end;

{ The content without the seal, which has to be right }
function ReadWhole(const FileName: string): string;
var
  Lines: TStringList;
  Seal: string;
begin
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
  if Copy(Result, 1, Length(Header)) <> Header then
    raise EFleetError.CreateFmt('%s is not a fleet file', [FileName]);
  Seal := Copy(Result, Length(Result) - SealLength + 1, SealLength);
  SetLength(Result, Length(Result) - SealLength);
  if Seal <> SealWord + SealOf(Result) + #13#10 then
    raise EFleetError.CreateFmt('%s was changed by hand', [FileName]);
end;

constructor TFleetStore.Create;
begin
  inherited Create;
  FItems := TList.Create;
  FIndex := TObjectIndex.Create;
end;

destructor TFleetStore.Destroy;
begin
  Clear;
  FIndex.Free;
  FItems.Free;
  inherited Destroy;
end;

procedure TFleetStore.Clear;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TFleetObject(FItems[I]).Free;
  FItems.Clear;
  FIndex.Clear;
  FLastId := 0;
end;

function TFleetStore.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TFleetStore.GetItem(Position: Integer): TFleetObject;
begin
  Result := TFleetObject(FItems[Position]);
end;

function TFleetStore.NextId: Integer;
begin
  Result := FLastId + 1;
end;

procedure TFleetStore.Add(Item: TFleetObject);
begin
  FItems.Add(Item);
  if Item.Id > FLastId then
    FLastId := Item.Id;
end;

function TFleetStore.VehicleOfPlate(const Plate: string): TVehicle;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if Items[I] is TVehicle then
    begin
      Result := TVehicle(Items[I]);
      if SameText(Result.Plate, Plate) then
        Exit;
    end;
  raise EFleetError.CreateFmt('Vehicle %s not found', [Plate]);
end;

function TFleetStore.LastService(Vehicle: TVehicle; Kind: TServiceKind): TService;
var
  I: Integer;
  Service: TService;
begin
  Result := nil;
  for I := 0 to Count - 1 do
    if Items[I] is TService then
    begin
      Service := TService(Items[I]);
      if (Service.Vehicle = Vehicle.Id) and (Service.Kind = Kind) and
        ((Result = nil) or (Service.Day >= Result.Day)) then
        Result := Service;
    end;
end;

procedure TFleetStore.SaveTo(const FileName: string);
var
  Writer: TObjectWriter;
  I: Integer;
  Text: string;
begin
  FIndex.Clear;
  Writer := TObjectWriter.Create(FIndex);
  try
    for I := 0 to Count - 1 do
      Writer.Write(Items[I]);
    Text := Header + Writer.Text;
  finally
    Writer.Free;
  end;
  WriteWhole(FileName, Text + SealWord + SealOf(Text) + #13#10);
  FIndex.SaveToFile(IndexName(FileName));
end;

procedure TFleetStore.LoadFrom(const FileName: string);
var
  Reader: TObjectReader;
begin
  Reader := TObjectReader.Create(ReadWhole(FileName));
  try
    Clear;
    Reader.Position := Length(Header);
    while not Reader.AtEnd do
      Add(Reader.Read);
  finally
    Reader.Free;
  end;
end;

function ReadOneObject(const FileName: string; Id: Integer): TFleetObject;
var
  Index: TObjectIndex;
  Reader: TObjectReader;
  Position: Integer;
begin
  Index := TObjectIndex.Create;
  try
    Index.LoadFromFile(IndexName(FileName));
    Position := Index.PositionOf(Id);
  finally
    Index.Free;
  end;
  if Position < 0 then
    raise EFleetError.CreateFmt('%s has no object %d', [FileName, Id]);
  Reader := TObjectReader.Create(ReadWhole(FileName));
  try
    Reader.Position := Length(Header) + Position;
    Result := Reader.Read;
  finally
    Reader.Free;
  end;
end;

end.
