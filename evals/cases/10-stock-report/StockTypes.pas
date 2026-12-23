unit StockTypes;

interface

type
  TStockRec = packed record
    Code: array[0..11] of Char;
    Quantity: Integer;
  end;

implementation

end.
