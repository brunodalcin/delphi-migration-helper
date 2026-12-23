unit StockReport;

interface

uses Classes;

procedure LoadReport(const FileName: string; Lines: TStrings);

implementation

uses SysUtils, StockTypes, TextPad;

procedure LoadReport(const FileName: string; Lines: TStrings);
var
  F: TFileStream;
  Rec: TStockRec;
  Code: string;
begin
  F := TFileStream.Create(FileName, fmOpenRead);
  try
    while F.Read(Rec, SizeOf(Rec)) = SizeOf(Rec) do
    begin
      Code := PChar(@Rec.Code[0]);
      Lines.Add(PadRight(Code, 12) + IntToStr(Rec.Quantity));
    end;
  finally
    F.Free;
  end;
end;

end.
