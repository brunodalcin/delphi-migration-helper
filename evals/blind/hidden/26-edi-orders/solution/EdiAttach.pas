unit EdiAttach;

interface

uses EdiTypes, EdiOrder;

{ A document that comes inside the order, encoded in Base64. Long ones come in several
  segments with the same name. }
procedure AddEncodedPart(Order: TPurchaseOrder; const Name, Encoded: string);

function AttachmentText(Order: TPurchaseOrder; const Name: string): string;

implementation

uses SysUtils, EdiBase64;

function FindAttachment(Order: TPurchaseOrder; const Name: string): TAttachment;
var
  I: Integer;
begin
  for I := 0 to Order.AttachmentCount - 1 do
  begin
    Result := Order.Attachments[I];
    if AnsiSameText(Result.Name, Name) then
      Exit;
  end;
  Result := nil;
end;

procedure AddEncodedPart(Order: TPurchaseOrder; const Name, Encoded: string);
var
  Attachment: TAttachment;
  Data: EdiTypes.TBytes;
begin
  Attachment := FindAttachment(Order, Name);
  if Attachment = nil then
    Attachment := Order.AddAttachment(Name);
  Data := DecodeBytes(Encoded);
  Attachment.Content := Attachment.Content + BytesToText(Data);
  Attachment.Control := (Attachment.Control + SumOfBytes(Data)) and $FFFFFF;
end;

function AttachmentText(Order: TPurchaseOrder; const Name: string): string;
var
  Attachment: TAttachment;
begin
  Attachment := FindAttachment(Order, Name);
  if Attachment = nil then
    EdiFail('Order %s has no document %s', [Order.Number, Name]);
  Result := Attachment.Content;
end;

end.
