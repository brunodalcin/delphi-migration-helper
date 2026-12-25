unit CgManifest;

interface

uses Classes, CgTypes;

type
  TContainer = class
  private
    FNumber: string;
    FConsignee: string;
    FCity: string;
    FOrigin: string;
    FGoods: TGoodsList;
    FStatus: TContainerStatus;
    FReference: string;
    FNote: string;
  public
    procedure AddGoods(const Goods: TGoods);
    function Weight: Integer;
    function Packages: Integer;
    function Value: Int64;
    property Number: string read FNumber;
    property Consignee: string read FConsignee;
    property City: string read FCity;
    property Origin: string read FOrigin;
    property Goods: TGoodsList read FGoods;
    property Status: TContainerStatus read FStatus write FStatus;
    property Reference: string read FReference write FReference;
    property Note: string read FNote write FNote;
  end;

  TManifest = class
  private
    FShip: string;
    FVoyage: string;
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TContainer;
  public
    constructor Create(const AShip, AVoyage: string);
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function Find(const Number: string): TContainer;
    property Ship: string read FShip;
    property Voyage: string read FVoyage;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TContainer read GetItem; default;
  end;

implementation

uses SysUtils, CgNumbers;

const
  MaxWeight = 30480;

procedure TContainer.AddGoods(const Goods: TGoods);
begin
  if Weight + Goods.Weight > MaxWeight then
    raise ECargoError.CreateFmt('Container %s is too heavy', [FNumber]);
  SetLength(FGoods, Length(FGoods) + 1);
  FGoods[High(FGoods)] := Goods;
end;

function TContainer.Weight: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(FGoods) do
    Inc(Result, FGoods[I].Weight);
end;

function TContainer.Packages: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(FGoods) do
    Inc(Result, FGoods[I].Packages);
end;

function TContainer.Value: Int64;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(FGoods) do
    Inc(Result, FGoods[I].Value);
end;

constructor TManifest.Create(const AShip, AVoyage: string);
begin
  inherited Create;
  FShip := AShip;
  FVoyage := AVoyage;
  FItems := TList.Create;
end;

destructor TManifest.Destroy;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TContainer(FItems[I]).Free;
  FItems.Free;
  inherited Destroy;
end;

function TManifest.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TManifest.GetItem(Index: Integer): TContainer;
begin
  Result := TContainer(FItems[Index]);
end;

{ C;number;consignee;city;origin opens a container, and G;code;text;packages;weight;cents
  puts goods into it. }
procedure TManifest.LoadFromFile(const FileName: string);
var
  Lines: TStringList;
  Line, Kind: string;
  Container: TContainer;
  Goods: TGoods;
  I: Integer;
begin
  Container := nil;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      Kind := UpperCase(NextField(Line));
      if Kind = 'C' then
      begin
        Container := TContainer.Create;
        FItems.Add(Container);
        Container.FNumber := CleanNumber(NextField(Line));
        Container.FConsignee := NextField(Line);
        Container.FCity := NextField(Line);
        Container.FOrigin := UpperCase(NextField(Line));
      end
      else if Kind = 'G' then
      begin
        if Container = nil then
          raise ECargoError.CreateFmt('Line %d: goods without a container', [I + 1]);
        Goods.Code := NextField(Line);
        Goods.Text := NextField(Line);
        Goods.Packages := StrToInt(NextField(Line));
        Goods.Weight := StrToInt(NextField(Line));
        Goods.Value := StrToInt64(NextField(Line));
        Container.AddGoods(Goods);
      end
      else if Kind <> '' then
        raise ECargoError.CreateFmt('Line %d of the manifest is wrong', [I + 1]);
    end;
  finally
    Lines.Free;
  end;
end;

function TManifest.Find(const Number: string): TContainer;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    Result := Items[I];
    if Result.Number = Number then
      Exit;
  end;
  raise ECargoError.CreateFmt('Container %s is not on board', [Number]);
end;

end.
