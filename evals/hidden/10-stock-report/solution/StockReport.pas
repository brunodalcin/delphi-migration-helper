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
  Code: AnsiString;
begin
  F := TFileStream.Create(FileName, fmOpenRead);
  try
    while F.Read(Rec, SizeOf(Rec)) = SizeOf(Rec) do
    begin
      SetString(Code, PAnsiChar(@Rec.Code[0]), Length(Rec.Code));
      if Pos(AnsiChar(#0), Code) > 0 then
        SetLength(Code, Pos(AnsiChar(#0), Code) - 1);
      Lines.Add(PadRight(string(Code), 12) + IntToStr(Rec.Quantity));
    end;
  finally
    F.Free;
  end;
end;

end.
