unit Measures;

interface

{ Units of measure, by the codes of the old mainframe system }
function MeasureCode(const Name: string): Integer;
function UnitName(Code: Integer): string;
function UnitDecimals(Code: Integer): Integer;
function QuantityText(Quantity: Currency; Code: Integer): string;
function ToBaseUnit(Quantity: Currency; Code: Integer; var BaseCode: Integer): Currency;

implementation

uses SysUtils, StkTypes;

type
  TMeasure = record
    Code: Integer;
    Name: string;
    Decimals: Integer;
    Base: Integer;
    Factor: Currency;
  end;

const
  Table: array[0..7] of TMeasure = (
    (Code: 1; Name: 'EA'; Decimals: 0; Base: 1; Factor: 1),
    (Code: 2; Name: 'DZ'; Decimals: 0; Base: 1; Factor: 12),
    (Code: 3; Name: 'BX'; Decimals: 0; Base: 1; Factor: 24),
    (Code: 10; Name: 'KG'; Decimals: 3; Base: 10; Factor: 1),
    (Code: 11; Name: 'G'; Decimals: 0; Base: 10; Factor: 0.001),
    (Code: 12; Name: 'TON'; Decimals: 3; Base: 10; Factor: 1000),
    (Code: 20; Name: 'M'; Decimals: 2; Base: 20; Factor: 1),
    (Code: 30; Name: 'L'; Decimals: 3; Base: 30; Factor: 1));

function IndexOfCode(Code: Integer): Integer;
var
  I: Integer;
begin
  for I := Low(Table) to High(Table) do
    if Table[I].Code = Code then
    begin
      Result := I;
      Exit;
    end;
  raise EStockError.CreateFmt('Unit of measure %d does not exist', [Code]);
end;

function MeasureCode(const Name: string): Integer;
var
  I: Integer;
begin
  for I := Low(Table) to High(Table) do
    if SameText(Table[I].Name, Trim(Name)) then
    begin
      Result := Table[I].Code;
      Exit;
    end;
  raise EStockError.CreateFmt('Unit of measure "%s" does not exist', [Name]);
end;

function UnitName(Code: Integer): string;
begin
  Result := Table[IndexOfCode(Code)].Name;
end;

function UnitDecimals(Code: Integer): Integer;
begin
  Result := Table[IndexOfCode(Code)].Decimals;
end;

function QuantityText(Quantity: Currency; Code: Integer): string;
var
  Units: Int64;
  Decimals, I: Integer;
  Scale: Int64;
begin
  Decimals := UnitDecimals(Code);
  Units := Round(Abs(Quantity) * 10000);
  Scale := 10000;
  for I := 1 to Decimals do
    Scale := Scale div 10;
  Units := (Units + Scale div 2) div Scale;
  Result := IntToStr(Units);
  while Length(Result) <= Decimals do
    Result := '0' + Result;
  if Decimals > 0 then
    Insert('.', Result, Length(Result) - Decimals + 1);
  if (Quantity < 0) and (Units > 0) then
    Result := '-' + Result;
end;

function ToBaseUnit(Quantity: Currency; Code: Integer; var BaseCode: Integer): Currency;
var
  Index: Integer;
begin
  Index := IndexOfCode(Code);
  BaseCode := Table[Index].Base;
  Result := Quantity * Table[Index].Factor;
end;

end.
