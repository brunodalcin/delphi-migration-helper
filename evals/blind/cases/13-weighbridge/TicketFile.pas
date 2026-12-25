unit TicketFile;

interface

uses TicketTypes;

procedure WriteTickets(const FileName: string; List: TTicketList);
procedure ReadTickets(const FileName: string; List: TTicketList);

implementation

uses SysUtils, Classes;

procedure WriteTickets(const FileName: string; List: TTicketList);
var
  Stream: TFileStream;
  Rec: TTicketRec;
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
      Rec.Gross := List[I]^.Gross;
      Rec.Tare := List[I]^.Tare;
      Rec.Price := List[I]^.Price;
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
  Rec: TTicketRec;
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
      List.Add(Rec);
    end;
  finally
    Stream.Free;
  end;
end;

end.
