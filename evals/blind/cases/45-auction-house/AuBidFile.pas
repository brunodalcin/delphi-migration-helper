unit AuBidFile;

interface

uses AuTypes;

{ The bids that people left at the desk, from the machine that reads the forms }
function ReadWrittenBids(const FileName: string; SaleNumber: Integer): TWrittenBids;

implementation

uses SysUtils, Classes;

type
  PFormHead = ^TFormHead;
  TFormHead = packed record
    Sale: Word;
    Paddle: Word;
    Lines: Byte;
    Cancelled: Byte;
  end;

  PFormLine = ^TFormLine;
  TFormLine = packed record
    Lot: Word;
    Highest: Integer;
  end;

function ReadWrittenBids(const FileName: string; SaleNumber: Integer): TWrittenBids;
var
  Data: TMemoryStream;
  P: Pointer;
  Head: TFormHead;
  Line: PFormLine;
  Rest, I, Count, Order: Integer;
begin
  Result := nil;
  Count := 0;
  Order := 0;
  Data := TMemoryStream.Create;
  try
    Data.LoadFromFile(FileName);
    P := Data.Memory;
    Rest := Data.Size;
    while Rest > 0 do
    begin
      if Rest < SizeOf(TFormHead) then
        raise EAuctionError.Create('The file of the bids is damaged');
      Head := PFormHead(P)^;
      Inc(Integer(P), SizeOf(TFormHead));
      Dec(Rest, SizeOf(TFormHead));
      if Rest < Head.Lines * SizeOf(TFormLine) then
        raise EAuctionError.Create('The file of the bids is damaged');
      Inc(Order);
      for I := 1 to Head.Lines do
      begin
        Line := P;
        Inc(Integer(P), SizeOf(TFormLine));
        Dec(Rest, SizeOf(TFormLine));
        if (Head.Sale <> SaleNumber) or (Head.Cancelled <> 0) or (Line^.Highest <= 0) then
          Continue;
        Inc(Count);
        SetLength(Result, Count);
        Result[Count - 1].Lot := Line^.Lot;
        Result[Count - 1].Paddle := Head.Paddle;
        Result[Count - 1].Highest := Line^.Highest;
        Result[Count - 1].Order := Order;
      end;
    end;
  finally
    Data.Free;
  end;
end;

end.
