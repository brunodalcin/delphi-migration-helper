unit InvoiceTypes;

interface

uses SysUtils, Classes;

type
  EInvoiceError = class(Exception);

  TInvoice = class
  private
    FNumber: Integer;
    FCustomer: string;
    FTaxId: string;
    FIssued: TDateTime;
    FCents: Int64;
  public
    constructor Create(ANumber: Integer; const ACustomer, ATaxId: string; AIssued: TDateTime;
      ACents: Int64);
    property Number: Integer read FNumber;
    property Customer: string read FCustomer;
    property TaxId: string read FTaxId;
    property Issued: TDateTime read FIssued;
    property Cents: Int64 read FCents;
  end;

  TInvoiceList = class
  private
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TInvoice;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure Add(Invoice: TInvoice);
    function Find(Number: Integer): TInvoice;
    function TotalCents: Int64;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TInvoice read GetItem; default;
  end;

function ValidTaxId(const Text: string): Boolean;

implementation

function CheckDigit(const Text: string; Size: Integer): Char;
var
  I, Weight, Sum: Integer;
begin
  Sum := 0;
  Weight := 2;
  for I := Size downto 1 do
  begin
    Inc(Sum, StrToInt(Text[I]) * Weight);
    Inc(Weight);
    if Weight > 9 then
      Weight := 2;
  end;
  Sum := 11 - Sum mod 11;
  if Sum > 9 then
    Sum := 0;
  Result := Chr(Ord('0') + Sum);
end;

function ValidTaxId(const Text: string): Boolean;
var
  I: Integer;
begin
  Result := Length(Text) = 14;
  for I := 1 to Length(Text) do
    if not (Text[I] in ['0'..'9']) then
      Result := False;
  if Result then
    Result := (CheckDigit(Text, 12) = Text[13]) and (CheckDigit(Text, 13) = Text[14]);
end;

constructor TInvoice.Create(ANumber: Integer; const ACustomer, ATaxId: string;
  AIssued: TDateTime; ACents: Int64);
begin
  inherited Create;
  if not ValidTaxId(ATaxId) then
    raise EInvoiceError.CreateFmt('Invalid tax number %s in invoice %d', [ATaxId, ANumber]);
  FNumber := ANumber;
  FCustomer := ACustomer;
  FTaxId := ATaxId;
  FIssued := AIssued;
  FCents := ACents;
end;

constructor TInvoiceList.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TInvoiceList.Destroy;
begin
  Clear;
  FItems.Free;
  inherited Destroy;
end;

function TInvoiceList.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TInvoiceList.GetItem(Index: Integer): TInvoice;
begin
  Result := TInvoice(FItems[Index]);
end;

procedure TInvoiceList.Clear;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TInvoice(FItems[I]).Free;
  FItems.Clear;
end;

procedure TInvoiceList.Add(Invoice: TInvoice);
begin
  if Find(Invoice.Number) <> nil then
  begin
    Invoice.Free;
    raise EInvoiceError.Create('Invoice already in the batch');
  end;
  FItems.Add(Invoice);
end;

function TInvoiceList.Find(Number: Integer): TInvoice;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Count - 1 do
    if Items[I].Number = Number then
      Result := Items[I];
end;

function TInvoiceList.TotalCents: Int64;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    Result := Result + Items[I].Cents;
end;

end.
