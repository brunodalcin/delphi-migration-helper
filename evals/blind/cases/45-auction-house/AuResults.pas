unit AuResults;

interface

uses AuLots;

{ The file with the results that the newspapers get }
procedure WriteResults(const FileName, House: string; Sale: Integer; Lots: TLotList);

implementation

uses SysUtils, Classes, AuTypes, AuText;

procedure WriteResults(const FileName, House: string; Sale: Integer; Lots: TLotList);
var
  F: TFileStream;
  Buffer: array[0..199] of Char;
  I, Sold, Total: Integer;
  Price: string;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    StrLFmt(Buffer, High(Buffer), 'SALE %d - %s'#13#10, [Sale, House]);
    F.WriteBuffer(Buffer, StrLen(Buffer));
    Sold := 0;
    Total := 0;
    for I := 0 to Lots.Count - 1 do
    begin
      Price := StateNames[Lots[I].State];
      if Lots[I].State = lsSold then
      begin
        Price := MoneyOfWhole(Lots[I].Hammer);
        Inc(Sold);
        Inc(Total, Lots[I].Hammer);
      end;
      StrLFmt(Buffer, High(Buffer), '%4d  %s  %10s'#13#10, [Lots[I].Number,
        Left(Lots[I].Title, 40), Price]);
      F.WriteBuffer(Buffer, StrLen(Buffer));
    end;
    StrLFmt(Buffer, High(Buffer), '%d of %d lots, %s'#13#10, [Sold, Lots.Count,
      MoneyOfWhole(Total)]);
    F.WriteBuffer(Buffer, StrLen(Buffer));
  finally
    F.Free;
  end;
end;

end.
