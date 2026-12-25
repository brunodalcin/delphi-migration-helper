unit StockCount;

interface

procedure ClearCount;
procedure LoadProducts(const FileName: string);
function LoadCollector(const FileName: string): Integer;
procedure AddReading(const Code, Place: string; Quantity: Integer);
procedure RemovePlace(const Place: string);
function PositionCount: Integer;
function PositionText(Index: Integer): string;
function QuantityAt(const Code, Place: string): Integer;
function QuantityOf(const Code: string): Integer;
procedure SaveSummary(const FileName: string);

implementation

uses SysUtils, Classes, CountTypes, SortedItems, CollectorFile, ProductNames;

var
  Items: TSortedItems;
  Names: TProductNames;

procedure ClearCount;
begin
  Items.Clear;
end;

procedure LoadProducts(const FileName: string);
begin
  Names.LoadFromFile(FileName);
end;

function LoadCollector(const FileName: string): Integer;
begin
  Result := ReadCollectorFile(FileName, Items);
end;

procedure AddReading(const Code, Place: string; Quantity: Integer);
begin
  Items.FindOrAdd(Code, Place).AddReading(Quantity);
end;

procedure RemovePlace(const Place: string);
var
  I: Integer;
begin
  for I := Items.Count - 1 downto 0 do
    if SameText(Items[I].Place, Place) then
      Items.Delete(I);
end;

function PositionCount: Integer;
begin
  Result := Items.Count;
end;

function PositionText(Index: Integer): string;
begin
  Result := Format('%s %s %d', [Items[Index].Code, Items[Index].Place, Items[Index].Quantity]);
end;

function QuantityAt(const Code, Place: string): Integer;
var
  Index: Integer;
begin
  Result := 0;
  if Items.Find(Code, UpperCase(Place), Index) then
    Result := Items[Index].Quantity;
end;

function QuantityOf(const Code: string): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Items.Count - 1 do
    if Items[I].Code = Code then
      Inc(Result, Items[I].Quantity);
end;

procedure SaveSummary(const FileName: string);
var
  Lines: TStringList;
  Code: string;
  I: Integer;
begin
  Lines := TStringList.Create;
  try
    Code := '';
    for I := 0 to Items.Count - 1 do
      if Items[I].Code <> Code then
      begin
        Code := Items[I].Code;
        Lines.Add(Format('%-13s %8d %s', [Code, QuantityOf(Code), Names.NameOf(Code)]));
      end;
    Lines.SaveToFile(FileName);
  finally
    Lines.Free;
  end;
end;

initialization
  Items := TSortedItems.Create;
  Names := TProductNames.Create;

finalization
  Names.Free;
  Items.Free;

end.
