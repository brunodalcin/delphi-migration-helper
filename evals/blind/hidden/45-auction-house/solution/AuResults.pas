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
  Line: AnsiString;
  I, Sold, Total: Integer;
  Price: string;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    Line := AnsiString(Format('SALE %d - %s'#13#10, [Sale, House]));
    F.WriteBuffer(Line[1], Length(Line));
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
      Line := AnsiString(Format('%4d  %s  %10s'#13#10, [Lots[I].Number,
        Left(Lots[I].Title, 40), Price]));
      F.WriteBuffer(Line[1], Length(Line));
    end;
    Line := AnsiString(Format('%d of %d lots, %s'#13#10, [Sold, Lots.Count,
      MoneyOfWhole(Total)]));
    F.WriteBuffer(Line[1], Length(Line));
  finally
    F.Free;
  end;
end;

end.
