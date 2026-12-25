unit EdiDesk;

interface

procedure ClearOrders;

{ Reads all the orders of an interchange and returns how many }
function ImportOrders(const FileName: string): Integer;
function OrderCount: Integer;
function OrderNumber(Index: Integer): string;
function OrderSummary(const Number: string): string;
function OrderTotal(const Number: string): Currency;
function OrderNotes(const Number: string): string;
function OrderDocument(const Number, Name: string): string;
function DocumentControl(const Number, Name: string): Integer;
function PartyName(const Number, Role: string): string;

{ Accepts all orders, with a message and, when Content is not empty, a document }
procedure WriteAnswer(const FileName, Supplier: string; Stamp: TDateTime;
  const Message, DocumentName, Content: string);

implementation

uses SysUtils, Classes, EdiTypes, EdiOrder, EdiReader, EdiResponse, EdiFile, EdiAttach,
  EdiDates;

var
  Orders: TList;
  LastSender: string;
  LastReference: string;

procedure ClearOrders;
var
  I: Integer;
begin
  for I := 0 to Orders.Count - 1 do
    TPurchaseOrder(Orders[I]).Free;
  Orders.Clear;
end;

function ImportOrders(const FileName: string): Integer;
var
  Reader: TOrderReader;
  Before: Integer;
begin
  Before := Orders.Count;
  Reader := TOrderReader.Create(Orders);
  try
    try
      Reader.Read(ReadTextFile(FileName));
    except
      { Nothing stays of an interchange with errors. }
      while Orders.Count > Before do
      begin
        TPurchaseOrder(Orders[Orders.Count - 1]).Free;
        Orders.Delete(Orders.Count - 1);
      end;
      raise;
    end;
    LastSender := Reader.Sender;
    LastReference := Reader.Reference;
  finally
    Reader.Free;
  end;
  Result := Orders.Count - Before;
end;

function FindOrder(const Number: string): TPurchaseOrder;
var
  I: Integer;
begin
  for I := 0 to Orders.Count - 1 do
  begin
    Result := TPurchaseOrder(Orders[I]);
    if Result.Number = Number then
      Exit;
  end;
  raise EEdiError.CreateFmt('Order %s not found', [Number]);
end;

function OrderCount: Integer;
begin
  Result := Orders.Count;
end;

function OrderNumber(Index: Integer): string;
begin
  Result := TPurchaseOrder(Orders[Index]).Number;
end;

function MoneyText(Value: Currency): string;
var
  Cents: Int64;
begin
  Cents := Round(Value * 100);
  Result := Format('%d.%.2d', [Cents div 100, Cents mod 100]);
end;

function OrderSummary(const Number: string): string;
var
  Order: TPurchaseOrder;
  I: Integer;
begin
  Order := FindOrder(Number);
  Result := Format('Order %s of %s for %s'#13#10, [TrimZeros(Order.Number), DateLabel(Order.Issued),
    DateLabel(Order.Delivery)]);
  Result := Result + Format('Buyer: %s, %s'#13#10, [Order.PartyOf('BY').Name,
    Order.PartyOf('BY').City]);
  for I := 0 to Order.LineCount - 1 do
    Result := Result + Format('%3d %-14s %-20s %10s'#13#10, [Order.Lines[I].Number,
      Order.Lines[I].Product, Copy(Order.Lines[I].Description, 1, 20),
      MoneyText(Order.Lines[I].Total)]);
  Result := Result + 'Total ' + Order.Currency + ' ' + MoneyText(Order.Total) + #13#10;
end;

function OrderTotal(const Number: string): Currency;
begin
  Result := FindOrder(Number).Total;
end;

function OrderNotes(const Number: string): string;
begin
  Result := FindOrder(Number).Notes;
end;

function OrderDocument(const Number, Name: string): string;
begin
  Result := AttachmentText(FindOrder(Number), Name);
end;

function DocumentControl(const Number, Name: string): Integer;
var
  Order: TPurchaseOrder;
  I: Integer;
begin
  Order := FindOrder(Number);
  Result := 0;
  for I := 0 to Order.AttachmentCount - 1 do
    if AnsiSameText(Order.Attachments[I].Name, Name) then
      Result := Order.Attachments[I].Control;
end;

function PartyName(const Number, Role: string): string;
begin
  Result := FindOrder(Number).PartyOf(Role).Name;
end;

procedure WriteAnswer(const FileName, Supplier: string; Stamp: TDateTime;
  const Message, DocumentName, Content: string);
var
  Writer: TResponseWriter;
  I: Integer;
begin
  if Orders.Count = 0 then
    raise EEdiError.Create('There are no orders to answer');
  Writer := TResponseWriter.Create(Supplier, LastSender, 'R' + LastReference, Stamp);
  try
    for I := 0 to Orders.Count - 1 do
      Writer.Answer(TPurchaseOrder(Orders[I]), Message);
    if Content <> '' then
      Writer.Attach(DocumentName, Content);
    WriteTextFile(FileName, Writer.Finish);
  finally
    Writer.Free;
  end;
end;

initialization
  Orders := TList.Create;

finalization
  ClearOrders;
  Orders.Free;

end.
