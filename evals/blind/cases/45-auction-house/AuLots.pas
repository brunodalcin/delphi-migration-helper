unit AuLots;

interface

uses Classes, AuTypes;

type
  TLotList = class
  private
    FLots: TList;
    function GetCount: Integer;
    function GetLot(Index: Integer): TLot;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function Get(Number: Integer): TLot;
    function NextWaiting: TLot;
    function CountIn(State: TLotState): Integer;
    property Count: Integer read GetCount;
    property Lots[Index: Integer]: TLot read GetLot; default;
  end;

implementation

uses SysUtils, AuText;

constructor TLotList.Create;
begin
  inherited Create;
  FLots := TList.Create;
end;

destructor TLotList.Destroy;
var
  I: Integer;
begin
  for I := 0 to FLots.Count - 1 do
    Lots[I].Free;
  FLots.Free;
  inherited Destroy;
end;

function TLotList.GetCount: Integer;
begin
  Result := FLots.Count;
end;

function TLotList.GetLot(Index: Integer): TLot;
begin
  Result := TLot(FLots[Index]);
end;

function CompareLots(Item1, Item2: Pointer): Integer;
begin
  Result := TLot(Item1).Number - TLot(Item2).Number;
end;

{ number, title, seller, estimate, reserve; the fields are separated by tabs }
procedure TLotList.LoadFromFile(const FileName: string);
var
  Lines: TStringList;
  Line: string;
  I: Integer;
  Lot: TLot;
begin
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      if Trim(Line) = '' then
        Continue;
      Lot := TLot.Create;
      FLots.Add(Lot);
      Lot.Number := StrToInt(TakeField(Line));
      Lot.Title := TakeField(Line);
      Lot.Seller := TakeField(Line);
      Lot.Estimate := StrToInt(TakeField(Line));
      Lot.Reserve := StrToIntDef(TakeField(Line), 0);
    end;
  finally
    Lines.Free;
  end;
  FLots.Sort(CompareLots);
  for I := 1 to Count - 1 do
    if Lots[I].Number = Lots[I - 1].Number then
      raise EAuctionError.CreateFmt('Lot %d is there twice', [Lots[I].Number]);
end;

function TLotList.Get(Number: Integer): TLot;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if Lots[I].Number = Number then
    begin
      Result := Lots[I];
      Exit;
    end;
  raise EAuctionError.CreateFmt('There is no lot %d', [Number]);
end;

function TLotList.NextWaiting: TLot;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Count - 1 do
    if Lots[I].State = lsWaiting then
    begin
      Result := Lots[I];
      Exit;
    end;
end;

function TLotList.CountIn(State: TLotState): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    if Lots[I].State = State then
      Inc(Result);
end;

end.
