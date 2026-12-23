unit RawRecords;

interface

type
  PStockRec = ^TStockRec;
  TStockRec = packed record
    Id: Integer;
    Quantity: Integer;
  end;

function SumQuantities(Data: Pointer; Count: Integer): Integer;

implementation

function SumQuantities(Data: Pointer; Count: Integer): Integer;
var
  P: PStockRec;
  I: Integer;
begin
  Result := 0;
  P := PStockRec(Data);
  for I := 1 to Count do
  begin
    Result := Result + P^.Quantity;
    Inc(P);
  end;
end;

end.
