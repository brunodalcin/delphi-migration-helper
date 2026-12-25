unit Costing;

interface

uses StkTypes;

{ Weighted average, calculated again at each receipt }
function AverageCost(Item: TStockItem): Currency;

{ Value of the balance when the oldest units leave first }
function FifoValue(Item: TStockItem): Currency;

{ Units that left from one day to another, both included }
function Consumption(Item: TStockItem; FromDay, ToDay: TDateTime): Currency;

function DaysOfStock(Item: TStockItem; FromDay, ToDay: TDateTime): Integer;

implementation

function RoundCost(Value: Double): Currency;
begin
  Result := Round(Value * 100);
  Result := Result / 100;
end;

function AverageCost(Item: TStockItem): Currency;
var
  I: Integer;
  Balance, Value: Double;
  Move: TStockMove;
begin
  Result := 0;
  Balance := 0;
  for I := 0 to Item.MoveCount - 1 do
  begin
    Move := Item.Moves[I];
    if Move.Kind = mkReceive then
    begin
      Value := Balance * Result + Move.Quantity * Move.Cost;
      Balance := Balance + Move.Quantity;
      if Balance > 0 then
        Result := RoundCost(Value / Balance);
    end
    else
      Balance := Balance + Move.Quantity;
    if Balance < 0 then
      Balance := 0;
  end;
end;

function FifoValue(Item: TStockItem): Currency;
var
  I: Integer;
  Left, Taken: Currency;
begin
  { The balance is made of the last receipts. }
  Result := 0;
  Left := Item.Balance;
  I := Item.MoveCount - 1;
  while (I >= 0) and (Left > 0) do
  begin
    if Item.Moves[I].Kind = mkReceive then
    begin
      Taken := Item.Moves[I].Quantity;
      if Taken > Left then
        Taken := Left;
      Result := Result + RoundCost(Taken * Item.Moves[I].Cost);
      Left := Left - Taken;
    end;
    Dec(I);
  end;
end;

function Consumption(Item: TStockItem; FromDay, ToDay: TDateTime): Currency;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Item.MoveCount - 1 do
    if (Item.Moves[I].Kind = mkIssue) and (Item.Moves[I].Day >= FromDay) and
      (Item.Moves[I].Day <= ToDay) then
      Result := Result - Item.Moves[I].Quantity;
end;

function DaysOfStock(Item: TStockItem; FromDay, ToDay: TDateTime): Integer;
var
  Used: Currency;
  Days: Integer;
begin
  Used := Consumption(Item, FromDay, ToDay);
  Days := Trunc(ToDay) - Trunc(FromDay) + 1;
  if Used <= 0 then
    Result := 999
  else
    Result := Trunc(Item.Balance * Days / Used);
  if Result > 999 then
    Result := 999;
end;

end.
