unit Ratios;

interface

uses ResultTypes;

function PercentOf(Part, Whole: Double): Double;
function TargetReached(Item: TBranchResult): Double;
function SalePerOrder(Item: TBranchResult): Double;
function Conversion(Item: TBranchResult): Double;

implementation

function PercentOf(Part, Whole: Double): Double;
begin
  if Whole = 0 then
    Result := 0
  else
    Result := Part / Whole * 100;
end;

function TargetReached(Item: TBranchResult): Double;
begin
  Result := PercentOf(Item.Sales, Item.Target);
end;

function SalePerOrder(Item: TBranchResult): Double;
var
  Orders: Double;
begin
  Orders := Item.Orders;
  if Orders = 0 then
    Result := 0
  else
    Result := Item.Sales / Orders;
end;

function Conversion(Item: TBranchResult): Double;
begin
  if Item.Visits = 0 then
    Result := 0
  else
    Result := PercentOf(Item.Orders, Item.Visits);
end;

end.
