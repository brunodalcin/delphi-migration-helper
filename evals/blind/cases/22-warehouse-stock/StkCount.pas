unit StkCount;

interface

uses Classes, StkTypes, ItemIndex, CollectorFile;

type
  TCountResult = record
    Adjusted: Integer;
    Unknown: Integer;
    Pending: Integer;
    Difference: Currency;     { in money, at average cost }
  end;

{ Brings the balance of each counted item to the counted quantity }
function ApplyCount(Items: TItemIndex; Counts: TCountList; Day: TDateTime;
  Messages: TStrings): TCountResult;

implementation

uses SysUtils, Measures, Costing;

function ApplyCount(Items: TItemIndex; Counts: TCountList; Day: TDateTime;
  Messages: TStrings): TCountResult;
var
  Done: TStringList;
  I: Integer;
  Item: TStockItem;
  Counted, Difference, Cost: Currency;
begin
  FillChar(Result, SizeOf(Result), 0);
  Done := TStringList.Create;
  try
    Done.Sorted := True;
    for I := 0 to Counts.Count - 1 do
    begin
      if Done.IndexOf(Counts[I].Code) >= 0 then
        Continue;
      Done.Add(Counts[I].Code);
      Item := Items.Find(Counts[I].Code);
      if Item = nil then
      begin
        Inc(Result.Unknown);
        Messages.Add(Counts[I].Code + ': not in the stock');
        Continue;
      end;
      if not Counts.QuantityOf(Counts[I].Code, Counted) then
      begin
        Inc(Result.Pending);
        Messages.Add(Counts[I].Code + ': count not finished');
        Continue;
      end;
      Difference := Counted - Item.Balance;
      if Difference = 0 then
        Continue;
      Cost := AverageCost(Item);
      Item.AddMove(mkAdjust, Day, Difference, Cost, 'COUNT ' + Counts[I].Clerk);
      Inc(Result.Adjusted);
      Result.Difference := Result.Difference + Difference * Cost;
      Messages.Add(Format('%s: %s', [Item.Code, QuantityText(Difference, Item.Measure)]));
    end;
  finally
    Done.Free;
  end;
end;

end.
