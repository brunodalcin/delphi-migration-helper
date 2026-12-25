unit StkReport;

interface

uses Classes, StkTypes, ItemIndex;

type
  TClassMark = 'A'..'C';

  { Position of the stock, with the ABC class of each item by value }
  TStockReport = class
  private
    FItems: TItemIndex;
    FLines: TStringList;
    FOrder: TList;
    procedure Classify;
    function ClassOf(Item: TStockItem): TClassMark;
    function DetailLine(Item: TStockItem): string;
  public
    constructor Create(AItems: TItemIndex);
    destructor Destroy; override;
    function Build(const Title: string): string;
    function TotalValue: Currency;
  end;

function MoneyText(Value: Currency): string;

implementation

uses SysUtils, Measures, Costing;

const
  LimitA = 80;     { percent of the value }
  LimitB = 95;

function MoneyText(Value: Currency): string;
var
  Cents: Int64;
begin
  Cents := Round(Value * 100);
  Result := IntToStr(Abs(Cents) mod 100);
  if Length(Result) < 2 then
    Result := '0' + Result;
  Result := IntToStr(Abs(Cents) div 100) + '.' + Result;
  if Cents < 0 then
    Result := '-' + Result;
end;

function Cell(const Text: string; Width: Integer): string;
begin
  Result := Copy(Text, 1, Width);
  Result := Result + StringOfChar(' ', Width - Length(Result));
end;

function CellRight(const Text: string; Width: Integer): string;
begin
  Result := StringOfChar(' ', Width - Length(Text)) + Text;
end;

constructor TStockReport.Create(AItems: TItemIndex);
begin
  inherited Create;
  FItems := AItems;
  FLines := TStringList.Create;
  FOrder := TList.Create;
end;

destructor TStockReport.Destroy;
begin
  FOrder.Free;
  FLines.Free;
  inherited Destroy;
end;

function CompareValues(Item1, Item2: Pointer): Integer;
var
  Value1, Value2: Currency;
begin
  Value1 := FifoValue(TStockItem(Item1));
  Value2 := FifoValue(TStockItem(Item2));
  if Value1 > Value2 then
    Result := -1
  else if Value1 < Value2 then
    Result := 1
  else
    Result := CompareStr(TStockItem(Item1).Code, TStockItem(Item2).Code);
end;

procedure TStockReport.Classify;
var
  I: Integer;
begin
  FOrder.Clear;
  for I := 0 to FItems.Count - 1 do
    FOrder.Add(FItems[I]);
  FOrder.Sort(CompareValues);
end;

function TStockReport.TotalValue: Currency;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to FItems.Count - 1 do
    Result := Result + FifoValue(FItems[I]);
end;

function TStockReport.ClassOf(Item: TStockItem): TClassMark;
var
  I: Integer;
  Before, Total: Currency;
begin
  Total := TotalValue;
  Before := 0;
  for I := 0 to FOrder.Count - 1 do
  begin
    if FOrder[I] = Item then
      Break;
    Before := Before + FifoValue(TStockItem(FOrder[I]));
  end;
  if Before * 100 < Total * LimitA then
    Result := 'A'
  else if Before * 100 < Total * LimitB then
    Result := 'B'
  else
    Result := 'C';
end;

function TStockReport.DetailLine(Item: TStockItem): string;
begin
  Result := Cell(Item.Code, 14) + Cell(Item.Description, 24) + ClassOf(Item) + ' ' +
    CellRight(QuantityText(Item.Balance, Item.Measure), 10) + ' ' +
    Cell(Measures.UnitName(Item.Measure), 4) + CellRight(MoneyText(AverageCost(Item)), 10) +
    CellRight(MoneyText(FifoValue(Item)), 12);
  if Item.Balance < Item.Minimum then
    Result := Result + ' *';
end;

function TStockReport.Build(const Title: string): string;
var
  I: Integer;
begin
  Classify;
  FLines.Clear;
  FLines.Add(Title);
  FLines.Add(StringOfChar('-', 76));
  for I := 0 to FItems.Count - 1 do
    FLines.Add(DetailLine(FItems[I]));
  FLines.Add(StringOfChar('-', 76));
  FLines.Add(Cell('Total', 64) + CellRight(MoneyText(TotalValue), 12));
  Result := FLines.Text;
end;

end.
