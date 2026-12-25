unit InvoiceBatch;

interface

procedure ClearBatch;
procedure AddInvoice(Number: Integer; const Customer, TaxId: string; Issued: TDateTime;
  Total: Currency);
function InvoiceCount: Integer;
function InvoiceCustomer(Number: Integer): string;
function InvoiceTotal(Number: Integer): Currency;
function BatchTotal: Currency;
function SaveBatch(const FileName: string): string;
procedure LoadBatch(const FileName: string);

implementation

uses SysUtils, InvoiceTypes, BatchFile;

var
  Batch: TInvoiceList;

procedure ClearBatch;
begin
  Batch.Clear;
end;

procedure AddInvoice(Number: Integer; const Customer, TaxId: string; Issued: TDateTime;
  Total: Currency);
begin
  Batch.Add(TInvoice.Create(Number, Trim(Customer), TaxId, Issued, Round(Total * 100)));
end;

function InvoiceCount: Integer;
begin
  Result := Batch.Count;
end;

function Find(Number: Integer): TInvoice;
begin
  Result := Batch.Find(Number);
  if Result = nil then
    raise EInvoiceError.CreateFmt('Invoice %d not found', [Number]);
end;

function InvoiceCustomer(Number: Integer): string;
begin
  Result := Find(Number).Customer;
end;

function InvoiceTotal(Number: Integer): Currency;
begin
  Result := Find(Number).Cents / 100;
end;

function BatchTotal: Currency;
begin
  Result := Batch.TotalCents / 100;
end;

function SaveBatch(const FileName: string): string;
begin
  Result := IntToHex(WriteBatch(FileName, Batch), 8);
end;

procedure LoadBatch(const FileName: string);
begin
  Batch.Clear;
  ReadBatch(FileName, Batch);
end;

initialization
  Batch := TInvoiceList.Create;

finalization
  Batch.Free;

end.
