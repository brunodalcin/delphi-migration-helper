unit ScReport;

interface

uses Classes, ScPupils, ScSubjects, ScMarks, ScRank;

procedure PrintReportCard(Lines: TStrings; const School: string; Pupil: TPupil;
  Subjects: TSubjectList; Marks: TMarkBook);
procedure PrintClassList(Lines: TStrings; const Klass: string; const Ranking: TRanking);

implementation

uses SysUtils, ScTypes, ScText, ScAverages;

const
  PageWidth = 64;

function Rule: string;
begin
  Result := StringOfChar('=', PageWidth);
end;

procedure PrintReportCard(Lines: TStrings; const School: string; Pupil: TPupil;
  Subjects: TSubjectList; Marks: TMarkBook);
var
  I, Term: Integer;
  Line: string;
begin
  Lines.Add(Center(School, PageWidth));
  Lines.Add(PadRight(Pupil.Name, PageWidth - 10) + PadLeft('class ' + Pupil.Klass, 10));
  Lines.Add(Rule);
  for I := 0 to Subjects.Count - 1 do
  begin
    if not Pupil.Attends(Subjects[I].Group) then
      Continue;
    Line := PadRight(Subjects[I].Title, 32);
    for Term := 1 to Terms do
      Line := Line + PadLeft(MarkText(TermMark(Marks, Pupil, Subjects[I], Term)), 8);
    Lines.Add(Line + PadLeft(MarkText(YearMark(Marks, Pupil, Subjects[I])), 8));
  end;
  Lines.Add(Rule);
  Lines.Add(PadRight(OutcomeNames[OutcomeOf(Marks, Pupil, Subjects)], 56) +
    PadLeft(MarkText(YearAverage(Marks, Pupil, Subjects)), 8));
end;

procedure PrintClassList(Lines: TStrings; const Klass: string; const Ranking: TRanking);
var
  I: Integer;
begin
  Lines.Add('Class ' + Klass);
  for I := 0 to High(Ranking) do
    Lines.Add(PadLeft(IntToStr(Ranking[I].Place), 3) + ' ' + PadRight(Ranking[I].Pupil.Name, 36) +
      PadLeft(MarkText(Ranking[I].Average), 6));
  Lines.Add(PadRight('Mean', 40) + PadLeft(MarkText(MeanOf(Ranking)), 6));
end;

end.
