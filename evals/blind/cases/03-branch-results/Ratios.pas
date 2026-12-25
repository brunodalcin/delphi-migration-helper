unit Ratios;

interface

uses ResultTypes;

function PercentOf(Part, Whole: Double): Double;
function TargetReached(Item: TBranchResult): Double;
function SalePerOrder(Item: TBranchResult): Double;
function Conversion(Item: TBranchResult): Double;

implementation

uses SysUtils;

function PercentOf(Part, Whole: Double): Double;
begin
  try
    Result := Part / Whole * 100;
  except
    on EZeroDivide do
      Result := 0;
    on EInvalidOp do
      Result := 0;
  end;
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
  try
    Result := Item.Sales / Orders;
  except
    on EMathError do
      Result := 0;
  end;
end;

function Conversion(Item: TBranchResult): Double;
begin
  if Item.Visits = 0 then
    Result := 0
  else
    Result := PercentOf(Item.Orders, Item.Visits);
end;

end.
