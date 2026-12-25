unit InvoiceXml;

interface

uses InvoiceTypes;

function XmlOf(Invoice: TInvoice): UTF8String;

implementation

uses SysUtils;

function Escape(const Text: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Text) do
    case Text[I] of
      '&': Result := Result + '&amp;';
      '<': Result := Result + '&lt;';
      '>': Result := Result + '&gt;';
      '"': Result := Result + '&quot;';
    else
      Result := Result + Text[I];
    end;
end;

function Element(const Name, Value: string): string;
begin
  Result := '<' + Name + '>' + Value + '</' + Name + '>';
end;

function CentsText(Cents: Int64): string;
begin
  Result := Format('%d.%.2d', [Cents div 100, Cents mod 100]);
end;

function XmlOf(Invoice: TInvoice): UTF8String;
var
  Text: string;
begin
  Text := Element('number', IntToStr(Invoice.Number)) +
    Element('issued', FormatDateTime('yyyy"-"mm"-"dd', Invoice.Issued)) +
    Element('taxId', Invoice.TaxId) +
    Element('customer', Escape(Invoice.Customer)) +
    Element('total', CentsText(Invoice.Cents));
  Result := UTF8Encode('<?xml version="1.0" encoding="UTF-8"?><invoice>' + Text + '</invoice>');
end;

end.
