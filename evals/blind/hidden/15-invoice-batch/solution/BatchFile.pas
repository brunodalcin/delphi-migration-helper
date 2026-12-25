unit BatchFile;

interface

uses InvoiceTypes;

function WriteBatch(const FileName: string; List: TInvoiceList): LongWord;
procedure ReadBatch(const FileName: string; List: TInvoiceList);

implementation

uses SysUtils, Classes, CheckedStream, InvoiceXml;

const
  BatchSign = $3142464E;

procedure PutInteger(Stream: TStream; Value: Integer);
begin
  Stream.WriteBuffer(Value, SizeOf(Value));
end;

procedure PutBytes(Stream: TStream; const Text: RawByteString);
begin
  PutInteger(Stream, Length(Text));
  if Text <> '' then
    Stream.WriteBuffer(Text[1], Length(Text));
end;

procedure PutText(Stream: TStream; const Text: string);
begin
  PutBytes(Stream, AnsiString(Text));
end;

function GetInteger(Stream: TStream): Integer;
begin
  Stream.ReadBuffer(Result, SizeOf(Result));
end;

function GetText(Stream: TStream): string;
var
  Size: Integer;
  Raw: AnsiString;
begin
  Size := GetInteger(Stream);
  if (Size < 0) or (Size > Stream.Size - Stream.Position) then
    raise EInvoiceError.Create('Batch file is damaged');
  SetLength(Raw, Size);
  if Size > 0 then
    Stream.ReadBuffer(Raw[1], Size);
  Result := string(Raw);
end;

function WriteBatch(const FileName: string; List: TInvoiceList): LongWord;
var
  Body: TCheckedStream;
  Issued: Double;
  Cents: Int64;
  I: Integer;
begin
  Body := TCheckedStream.Create;
  try
    PutInteger(Body, BatchSign);
    PutInteger(Body, List.Count);
    for I := 0 to List.Count - 1 do
    begin
      PutInteger(Body, List[I].Number);
      Issued := List[I].Issued;
      Body.WriteBuffer(Issued, SizeOf(Issued));
      Cents := List[I].Cents;
      Body.WriteBuffer(Cents, SizeOf(Cents));
      PutText(Body, List[I].TaxId);
      PutText(Body, List[I].Customer);
      PutBytes(Body, XmlOf(List[I]));
    end;
    Result := Body.Sum;
    Body.WriteBuffer(Result, SizeOf(Result));
    Body.SaveToFile(FileName);
  finally
    Body.Free;
  end;
end;

procedure ReadBatch(const FileName: string; List: TInvoiceList);
var
  Stream: TFileStream;
  Number, Count, I: Integer;
  Issued: Double;
  Cents: Int64;
  TaxId, Customer: string;
begin
  Stream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    if GetInteger(Stream) <> BatchSign then
      raise EInvoiceError.Create('Not a batch file');
    Count := GetInteger(Stream);
    for I := 1 to Count do
    begin
      Number := GetInteger(Stream);
      Stream.ReadBuffer(Issued, SizeOf(Issued));
      Stream.ReadBuffer(Cents, SizeOf(Cents));
      TaxId := GetText(Stream);
      Customer := GetText(Stream);
      GetText(Stream);
      List.Add(TInvoice.Create(Number, Customer, TaxId, Issued, Cents));
    end;
  finally
    Stream.Free;
  end;
end;

end.
