unit BxArchive;

interface

uses BxOrders;

{ All orders in one file. The layout is in docs/order-file.md }
procedure SaveOrderFile(const FileName: string; Orders: TOrderList);
procedure LoadOrderFile(const FileName: string; Orders: TOrderList);

implementation

uses BxTypes, BxStream, SysUtils, Classes;

const
  FileMark = $31584F42;

procedure SaveOrderFile(const FileName: string; Orders: TOrderList);
var
  F: TFileStream;
  Writer: TBinaryWriter;
  Order: TOrder;
  I, J: Integer;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    Writer := TBinaryWriter.Create(F);
    try
      Writer.PutLong(FileMark);
      for I := 0 to Orders.Count - 1 do
      begin
        Order := Orders[I];
        Writer.PutLong(Order.Id);
        Writer.PutLong(Order.ShowId);
        Writer.PutText(Order.Buyer);
        Writer.PutText(Order.Email);
        Writer.PutByte(Ord(Order.State));
        Writer.PutWord(Length(Order.Seats));
        for J := 0 to High(Order.Seats) do
        begin
          Writer.PutByte(Order.Seats[J].Row);
          Writer.PutByte(Order.Seats[J].Number);
          Writer.PutByte(Ord(Order.Seats[J].Kind));
          Writer.PutLong(Order.Seats[J].Cents);
        end;
      end;
    finally
      Writer.Free;
    end;
  finally
    F.Free;
  end;
end;

procedure ReadOrder(Reader: TBinaryReader; Order: TOrder);
var
  I: Integer;
begin
  Order.Id := Reader.GetLong;
  Order.ShowId := Reader.GetLong;
  Order.Buyer := Reader.GetText;
  Order.Email := Reader.GetText;
  Order.State := TOrderState(Reader.GetByte);
  SetLength(Order.Seats, Reader.GetWord);
  for I := 0 to High(Order.Seats) do
  begin
    Order.Seats[I].Row := Reader.GetByte;
    Order.Seats[I].Number := Reader.GetByte;
    Order.Seats[I].Kind := TPriceKind(Reader.GetByte);
    Order.Seats[I].Cents := Reader.GetLong;
  end;
end;

procedure LoadOrderFile(const FileName: string; Orders: TOrderList);
var
  F: TFileStream;
  Reader: TBinaryReader;
  Order: TOrder;
begin
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    Reader := TBinaryReader.Create(F);
    try
      if Reader.GetLong <> FileMark then
        raise EBoxError.CreateFmt('%s is not a file of orders', [FileName]);
      Orders.Clear;
      while not Reader.Finished do
      begin
        Order := TOrder.Create;
        try
          ReadOrder(Reader, Order);
          Orders.Put(Order);
        except
          Order.Free;
          raise;
        end;
      end;
    finally
      Reader.Free;
    end;
  finally
    F.Free;
  end;
end;

end.
