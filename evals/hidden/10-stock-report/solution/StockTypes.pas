unit StockTypes;

interface

type
  TStockRec = packed record
    Code: array[0..11] of AnsiChar;
    Quantity: Integer;
  end;

implementation

end.
