unit ItemIndex;

interface

uses StkTypes;

type
  PItemSlots = ^TItemSlots;
  TItemSlots = array[0..MaxInt div 16 - 1] of TStockItem;

  { Items in the order of the code. Owns them. }
  TItemIndex = class
  private
    FSlots: PItemSlots;
    FCount: Integer;
    FCapacity: Integer;
    function GetItem(Index: Integer): TStockItem;
    procedure Grow;
    function Search(const Code: string; var Index: Integer): Boolean;
  public
    destructor Destroy; override;
    procedure Add(Item: TStockItem);
    procedure Clear;
    procedure Delete(Index: Integer);
    function Find(const Code: string): TStockItem;
    function IndexOf(const Code: string): Integer;
    property Count: Integer read FCount;
    property Items[Index: Integer]: TStockItem read GetItem; default;
  end;

implementation

uses SysUtils;

const
  SlotSize = SizeOf(Pointer);

destructor TItemIndex.Destroy;
begin
  Clear;
  inherited Destroy;
end;

procedure TItemIndex.Clear;
var
  I: Integer;
begin
  for I := 0 to FCount - 1 do
    FSlots^[I].Free;
  FCount := 0;
  FCapacity := 0;
  ReallocMem(FSlots, 0);
end;

function TItemIndex.GetItem(Index: Integer): TStockItem;
begin
  if (Index < 0) or (Index >= FCount) then
    raise EStockError.CreateFmt('There is no item %d', [Index]);
  Result := FSlots^[Index];
end;

procedure TItemIndex.Grow;
begin
  if FCapacity < 64 then
    FCapacity := FCapacity + 16
  else
    FCapacity := FCapacity + FCapacity div 2;
  ReallocMem(FSlots, FCapacity * SlotSize);
end;

function TItemIndex.Search(const Code: string; var Index: Integer): Boolean;
var
  Low, High, Middle, Order: Integer;
begin
  Result := False;
  Low := 0;
  High := FCount - 1;
  while Low <= High do
  begin
    Middle := (Low + High) div 2;
    Order := CompareStr(FSlots^[Middle].Code, Code);
    if Order < 0 then
      Low := Middle + 1
    else
    begin
      High := Middle - 1;
      if Order = 0 then
      begin
        Result := True;
        Low := Middle;
      end;
    end;
  end;
  Index := Low;
end;

procedure TItemIndex.Add(Item: TStockItem);
var
  Index: Integer;
begin
  if Search(Item.Code, Index) then
    raise EStockError.CreateFmt('Item %s already exists', [Item.Code]);
  if FCount = FCapacity then
    Grow;
  if Index < FCount then
    Move(FSlots^[Index], FSlots^[Index + 1], (FCount - Index) * SlotSize);
  FSlots^[Index] := Item;
  Inc(FCount);
end;

procedure TItemIndex.Delete(Index: Integer);
begin
  GetItem(Index).Free;
  Dec(FCount);
  if Index < FCount then
    Move(FSlots^[Index + 1], FSlots^[Index], (FCount - Index) * SlotSize);
end;

function TItemIndex.IndexOf(const Code: string): Integer;
begin
  if not Search(Code, Result) then
    Result := -1;
end;

function TItemIndex.Find(const Code: string): TStockItem;
var
  Index: Integer;
begin
  if Search(Code, Index) then
    Result := FSlots^[Index]
  else
    Result := nil;
end;

end.
