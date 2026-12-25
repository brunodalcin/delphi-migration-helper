unit PriceList;

interface

procedure ClearPrices;
procedure ImportPrices(const FileName: string);
function PriceCount: Integer;
function PriceOf(const Code: string): Currency;
function ShelfTag(const Code: string): string;
procedure SaveCache(const FileName: string);
procedure LoadCache(const FileName: string);

implementation

uses PriceTypes, PriceText, PriceImport, PriceCache;

var
  Table: TPriceTable;

function Need(const Code: string): TPriceItem;
begin
  Result := Table.Find(Code);
  if Result = nil then
    raise EPriceError.CreateFmt('Unknown product %s', [Code]);
end;

procedure ClearPrices;
begin
  Table.Clear;
end;

procedure ImportPrices(const FileName: string);
begin
  ImportLines(FileName, Table);
end;

function PriceCount: Integer;
begin
  Result := Table.Count;
end;

function PriceOf(const Code: string): Currency;
begin
  Result := Need(Code).Price;
end;

function ShelfTag(const Code: string): string;
var
  Item: TPriceItem;
begin
  Item := Need(Code);
  Result := TagText(Item.Description) + ' / ' + PriceToText(Item.Price) + ' / ' +
    DateToText(Item.ValidFrom);
end;

procedure SaveCache(const FileName: string);
begin
  WriteCache(FileName, Table);
end;

procedure LoadCache(const FileName: string);
begin
  Table.Clear;
  ReadCache(FileName, Table);
end;

initialization
  Table := TPriceTable.Create;

finalization
  Table.Free;

end.
