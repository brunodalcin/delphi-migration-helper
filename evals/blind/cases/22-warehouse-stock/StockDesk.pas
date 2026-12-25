unit StockDesk;

interface

procedure OpenStock;
procedure CloseStock;
procedure AddItem(const Code, Description, Measure: string; Minimum: Currency);
procedure Receive(const Code: string; Day: TDateTime; Quantity, Cost: Currency;
  const Document: string);
procedure Issue(const Code: string; Day: TDateTime; Quantity: Currency;
  const Document: string);
function ItemCount: Integer;
function ItemCode(Index: Integer): string;
function Description(const Code: string): string;
function Balance(const Code: string): Currency;
function Average(const Code: string): Currency;
function StockValue(const Code: string): Currency;
function LastDocument(const Code: string): string;
function StockDays(const Code: string; FromDay, ToDay: TDateTime): Integer;
procedure RemoveItem(const Code: string);
procedure SaveStock(const FileName: string);
procedure LoadStock(const FileName: string);
function ImportCount(const FileName: string; Day: TDateTime): string;
function PositionReport(const Title: string): string;
procedure PrintLabels(const FileName, Code: string; Copies: Integer);

implementation

uses SysUtils, Classes, StkTypes, Measures, ItemIndex, Costing, CollectorFile, StkCount,
  StkStore, StkLabel, StkReport;

var
  Items: TItemIndex;

function Need(const Code: string): TStockItem;
begin
  Result := Items.Find(Code);
  if Result = nil then
    raise EStockError.CreateFmt('Item %s not found', [Code]);
end;

procedure OpenStock;
begin
  Items.Clear;
end;

procedure CloseStock;
begin
  Items.Clear;
end;

procedure AddItem(const Code, Description, Measure: string; Minimum: Currency);
begin
  if Items.Find(Code) <> nil then
    raise EStockError.CreateFmt('Item %s already exists', [Code]);
  Items.Add(TStockItem.Create(Code, Description, MeasureCode(Measure), Minimum));
end;

procedure Receive(const Code: string; Day: TDateTime; Quantity, Cost: Currency;
  const Document: string);
begin
  if (Quantity <= 0) or (Cost < 0) then
    raise EStockError.Create('Invalid receipt');
  Need(Code).AddMove(mkReceive, Day, Quantity, Cost, Document);
end;

procedure Issue(const Code: string; Day: TDateTime; Quantity: Currency;
  const Document: string);
var
  Item: TStockItem;
begin
  Item := Need(Code);
  if Quantity <= 0 then
    raise EStockError.Create('Invalid issue');
  if Quantity > Item.Balance then
    raise EStockError.CreateFmt('Item %s: only %s in stock',
      [Code, QuantityText(Item.Balance, Item.Measure)]);
  Item.AddMove(mkIssue, Day, -Quantity, AverageCost(Item), Document);
end;

function ItemCount: Integer;
begin
  Result := Items.Count;
end;

function ItemCode(Index: Integer): string;
begin
  Result := Items[Index].Code;
end;

function Description(const Code: string): string;
begin
  Result := Need(Code).Description;
end;

function Balance(const Code: string): Currency;
begin
  Result := Need(Code).Balance;
end;

function Average(const Code: string): Currency;
begin
  Result := AverageCost(Need(Code));
end;

function StockValue(const Code: string): Currency;
begin
  Result := FifoValue(Need(Code));
end;

function LastDocument(const Code: string): string;
var
  Item: TStockItem;
begin
  Item := Need(Code);
  if Item.MoveCount = 0 then
    Result := ''
  else
    Result := Item.Moves[Item.MoveCount - 1].Document;
end;

function StockDays(const Code: string; FromDay, ToDay: TDateTime): Integer;
begin
  Result := DaysOfStock(Need(Code), FromDay, ToDay);
end;

procedure RemoveItem(const Code: string);
begin
  if Need(Code).Balance <> 0 then
    raise EStockError.CreateFmt('Item %s still has a balance', [Code]);
  Items.Delete(Items.IndexOf(Code));
end;

procedure SaveStock(const FileName: string);
begin
  SaveItems(FileName, Items);
end;

procedure LoadStock(const FileName: string);
begin
  LoadItems(FileName, Items);
end;

function ImportCount(const FileName: string; Day: TDateTime): string;
var
  Counts: TCountList;
  Messages: TStringList;
  Totals: TCountResult;
begin
  Counts := TCountList.Create;
  Messages := TStringList.Create;
  try
    Counts.LoadFromFile(FileName);
    Totals := ApplyCount(Items, Counts, Day, Messages);
    Messages.Add(Format('%d adjusted, %d unknown, %d not finished, difference %s',
      [Totals.Adjusted, Totals.Unknown, Totals.Pending, MoneyText(Totals.Difference)]));
    Result := Messages.Text;
  finally
    Messages.Free;
    Counts.Free;
  end;
end;

function PositionReport(const Title: string): string;
var
  Report: TStockReport;
begin
  Report := TStockReport.Create(Items);
  try
    Result := Report.Build(Title);
  finally
    Report.Free;
  end;
end;

procedure PrintLabels(const FileName, Code: string; Copies: Integer);
var
  Job: TLabelJob;
begin
  Job := TLabelJob.Create;
  try
    Job.AddItem(Need(Code), Copies);
    Job.SaveToFile(FileName);
  finally
    Job.Free;
  end;
end;

initialization
  Items := TItemIndex.Create;

finalization
  Items.Free;

end.
