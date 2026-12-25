unit SortedItems;

interface

uses CountTypes;

type
  PItemArray = ^TItemArray;
  TItemArray = array[0..MaxInt div SizeOf(Pointer) - 1] of TCountItem;

  TSortedItems = class
  private
    FItems: PItemArray;
    FCount: Integer;
    FCapacity: Integer;
    procedure SetCapacity(Value: Integer);
    function GetItem(Index: Integer): TCountItem;
  public
    destructor Destroy; override;
    procedure Clear;
    function Find(const Code, Place: string; var Index: Integer): Boolean;
    function FindOrAdd(const Code, Place: string): TCountItem;
    procedure Delete(Index: Integer);
    property Count: Integer read FCount;
    property Items[Index: Integer]: TCountItem read GetItem; default;
  end;

implementation

uses SysUtils;

const
  GrowBy = 32;

destructor TSortedItems.Destroy;
begin
  Clear;
  inherited Destroy;
end;

procedure TSortedItems.SetCapacity(Value: Integer);
begin
  ReallocMem(FItems, Value * SizeOf(Pointer));
  FCapacity := Value;
end;

function TSortedItems.GetItem(Index: Integer): TCountItem;
begin
  if (Index < 0) or (Index >= FCount) then
    raise ECountError.CreateFmt('Item %d does not exist', [Index]);
  Result := FItems^[Index];
end;

procedure TSortedItems.Clear;
var
  I: Integer;
begin
  for I := 0 to FCount - 1 do
    FItems^[I].Free;
  FCount := 0;
  SetCapacity(0);
end;

function TSortedItems.Find(const Code, Place: string; var Index: Integer): Boolean;
var
  Low, High, Middle, Order: Integer;
begin
  Result := False;
  Low := 0;
  High := FCount - 1;
  while Low <= High do
  begin
    Middle := (Low + High) shr 1;
    Order := CompareKeys(FItems^[Middle].Code, FItems^[Middle].Place, Code, Place);
    if Order < 0 then
      Low := Middle + 1
    else
    begin
      High := Middle - 1;
      if Order = 0 then
        Result := True;
    end;
  end;
  Index := Low;
end;

function TSortedItems.FindOrAdd(const Code, Place: string): TCountItem;
var
  Index: Integer;
begin
  Result := TCountItem.Create(Code, Place);
  if Find(Result.Code, Result.Place, Index) then
  begin
    Result.Free;
    Result := FItems^[Index];
    Exit;
  end;
  if FCount = FCapacity then
    SetCapacity(FCapacity + GrowBy);
  if Index < FCount then
    Move(FItems^[Index], FItems^[Index + 1], (FCount - Index) * SizeOf(Pointer));
  FItems^[Index] := Result;
  Inc(FCount);
end;

procedure TSortedItems.Delete(Index: Integer);
begin
  GetItem(Index).Free;
  Dec(FCount);
  if Index < FCount then
    Move(FItems^[Index + 1], FItems^[Index], (FCount - Index) * SizeOf(Pointer));
end;

end.
