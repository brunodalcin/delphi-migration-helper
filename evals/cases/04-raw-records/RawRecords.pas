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
  P: PChar;
  I: Integer;
begin
  Result := 0;
  P := PChar(Data);
  for I := 1 to Count do
  begin
    Result := Result + PStockRec(P)^.Quantity;
    Inc(P, SizeOf(TStockRec));
  end;
end;

end.
