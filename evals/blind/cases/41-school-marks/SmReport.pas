unit SmReport;

interface

uses SmTypes, SmMarks, SmResult, SmRtf;

procedure WriteReportCard(Rtf: TRtfWriter; const School: string; Year: Integer;
  YearResult: TYearResult; Marks: TMarkBook);
function ClassTable(Results: array of TYearResult): string;

implementation

uses SysUtils, Classes, SmText;

procedure WriteReportCard(Rtf: TRtfWriter; const School: string; Year: Integer;
  YearResult: TYearResult; Marks: TMarkBook);
var
  Subjects: TStringList;
  Cells: array[0..TermCount + 1] of string;
  I, Term: Integer;
  Average: Currency;
begin
  Rtf.Paragraph(School, 32, True, True);
  Rtf.Paragraph(YearResult.Student.Name + ' (' + YearResult.Student.Group + ')', 24, False,
    False);
  Subjects := TStringList.Create;
  try
    Marks.ListSubjects(Subjects);
    for I := 0 to Subjects.Count - 1 do
    begin
      if not Marks.YearAverage(YearResult.Student.Number, Subjects[I], Average) then
        Continue;
      Cells[0] := Subjects[I];
      Cells[TermCount + 1] := MarkText(Average);
      for Term := 1 to TermCount do
        if Marks.TermAverage(YearResult.Student.Number, Subjects[I], Term, Average) then
          Cells[Term] := MarkText(Average)
        else
          Cells[Term] := '-';
      Rtf.Row(Cells, [3000, 900, 900, 900, 900, 1100]);
    end;
  finally
    Subjects.Free;
  end;
  Rtf.Paragraph(Format('%d: %s, %d absences', [Year, OutcomeNames[YearResult.Outcome],
    YearResult.Absences]), 20, True, False);
  Rtf.NewPage;
end;

function ClassTable(Results: array of TYearResult): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(Results) do
    Result := Result + FitRight(IntToStr(Results[I].Place), 3) + ' ' +
      Fit(Results[I].Student.Name, 28) + FitRight(CurrToStrF(Results[I].General, ffFixed, 0), 4) +
      FitRight(IntToStr(Results[I].Absences), 4) + ' ' + OutcomeNames[Results[I].Outcome] + #13#10;
end;

end.
