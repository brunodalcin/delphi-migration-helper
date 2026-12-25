unit PriceTypes;

interface

uses SysUtils, Classes;

type
  EPriceError = class(Exception);

  TPriceItem = class
  public
    Code: string;
    Description: string;
    Price: Currency;
    ValidFrom: TDateTime;
  end;

  TPriceTable = class
  private
    FItems: TStringList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TPriceItem;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function Find(const Code: string): TPriceItem;
    function Obtain(const Code: string): TPriceItem;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TPriceItem read GetItem; default;
  end;

function ValidBarcode(const Code: string): Boolean;

implementation

function ValidBarcode(const Code: string): Boolean;
var
  I, Sum, Digit: Integer;
begin
  Result := False;
  if Length(Code) <> 13 then
    Exit;
  Sum := 0;
  for I := 1 to 13 do
  begin
    if not (Code[I] in ['0'..'9']) then
      Exit;
    Digit := Ord(Code[I]) - Ord('0');
    if Odd(I) then
      Inc(Sum, Digit)
    else
      Inc(Sum, Digit * 3);
  end;
  Result := Sum mod 10 = 0;
end;

constructor TPriceTable.Create;
begin
  inherited Create;
  FItems := TStringList.Create;
  FItems.Sorted := True;
end;

destructor TPriceTable.Destroy;
begin
  Clear;
  FItems.Free;
  inherited Destroy;
end;

procedure TPriceTable.Clear;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    FItems.Objects[I].Free;
  FItems.Clear;
end;

function TPriceTable.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TPriceTable.GetItem(Index: Integer): TPriceItem;
begin
  Result := TPriceItem(FItems.Objects[Index]);
end;

function TPriceTable.Find(const Code: string): TPriceItem;
var
  Index: Integer;
begin
  if FItems.Find(Code, Index) then
    Result := Items[Index]
  else
    Result := nil;
end;

function TPriceTable.Obtain(const Code: string): TPriceItem;
begin
  if not ValidBarcode(Code) then
    raise EPriceError.CreateFmt('Invalid barcode %s', [Code]);
  Result := Find(Code);
  if Result = nil then
  begin
    Result := TPriceItem.Create;
    Result.Code := Code;
    FItems.AddObject(Code, Result);
  end;
end;

end.
