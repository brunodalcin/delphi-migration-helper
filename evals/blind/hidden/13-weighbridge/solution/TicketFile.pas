unit TicketFile;

interface

uses TicketTypes;

procedure WriteTickets(const FileName: string; List: TTicketList);
procedure ReadTickets(const FileName: string; List: TTicketList);

implementation

uses SysUtils, Classes;

type
  TRawExtended = packed record
    Fraction: Int64;
    Exponent: Word;
  end;

  TFileRec59 = packed record
    Number: Integer;
    Plate: TPlate;
    Product: TProduct;
    Gross: TRawExtended;
    Tare: TRawExtended;
    Price: TRawExtended;
    Closed: Boolean;
  end;

const
  ExponentShift = 16383 - 1023;
  FractionMask = Int64($FFFFFFFFFFFFF);

function ToRaw(Value: Double): TRawExtended;
var
  Bits: Int64;
begin
  Result.Fraction := 0;
  Result.Exponent := 0;
  if Value <= 0 then
    Exit;
  Move(Value, Bits, SizeOf(Bits));
  Result.Fraction := ((Bits and FractionMask) shl 11) or Low(Int64);
  Result.Exponent := Word(Bits shr 52) + ExponentShift;
end;

function FromRaw(const Raw: TRawExtended): Double;
var
  Bits: Int64;
begin
  Result := 0;
  if Raw.Exponent = 0 then
    Exit;
  Bits := (Int64(Raw.Exponent - ExponentShift) shl 52) or ((Raw.Fraction shr 11) and FractionMask);
  Move(Bits, Result, SizeOf(Bits));
end;

procedure WriteTickets(const FileName: string; List: TTicketList);
var
  Stream: TFileStream;
  Rec: TFileRec59;
  I: Integer;
begin
  Stream := TFileStream.Create(FileName, fmCreate);
  try
    for I := 0 to List.Count - 1 do
    begin
      FillChar(Rec, SizeOf(Rec), 0);
      Rec.Number := List[I]^.Number;
      Rec.Plate := List[I]^.Plate;
      Rec.Product := List[I]^.Product;
      Rec.Gross := ToRaw(List[I]^.Gross);
      Rec.Tare := ToRaw(List[I]^.Tare);
      Rec.Price := ToRaw(List[I]^.Price);
      Rec.Closed := List[I]^.Closed;
      Stream.WriteBuffer(Rec, SizeOf(Rec));
    end;
  finally
    Stream.Free;
  end;
end;

procedure ReadTickets(const FileName: string; List: TTicketList);
var
  Stream: TFileStream;
  Rec: TFileRec59;
  Item: TTicketRec;
  I: Integer;
begin
  Stream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    if Stream.Size mod SizeOf(Rec) <> 0 then
      raise EScaleError.Create('Ticket file is damaged');
    List.Clear;
    for I := 1 to Stream.Size div SizeOf(Rec) do
    begin
      Stream.ReadBuffer(Rec, SizeOf(Rec));
      FillChar(Item, SizeOf(Item), 0);
      Item.Number := Rec.Number;
      Item.Plate := Rec.Plate;
      Item.Product := Rec.Product;
      Item.Gross := FromRaw(Rec.Gross);
      Item.Tare := FromRaw(Rec.Tare);
      Item.Price := FromRaw(Rec.Price);
      Item.Closed := Rec.Closed;
      List.Add(Item);
    end;
  finally
    Stream.Free;
  end;
end;

end.
