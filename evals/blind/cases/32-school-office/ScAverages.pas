unit ScAverages;

interface

uses ScTypes, ScPupils, ScSubjects, ScMarks;

{ All results are in hundredths, or NoMark. Fractions of a hundredth are dropped. }
function TermMark(Marks: TMarkBook; Pupil: TPupil; Subject: TSubject; Term: Integer): Integer;
function YearMark(Marks: TMarkBook; Pupil: TPupil; Subject: TSubject): Integer;
function YearAverage(Marks: TMarkBook; Pupil: TPupil; Subjects: TSubjectList): Integer;
function OutcomeOf(Marks: TMarkBook; Pupil: TPupil; Subjects: TSubjectList): TOutcome;

implementation

const
  AllowedFailures = 2;
  AbsenceLimit = 25;     { percent of the hours of the year }
  SchoolWeeks = 38;

function TermMark(Marks: TMarkBook; Pupil: TPupil; Subject: TSubject; Term: Integer): Integer;
var
  I, Sum, Weight: Integer;
  Mark: TMark;
begin
  Sum := 0;
  Weight := 0;
  for I := 0 to Marks.Count - 1 do
  begin
    Mark := Marks[I];
    if (Mark.Pupil = Pupil) and (Mark.Subject = Subject) and (Mark.Term = Term) then
    begin
      Inc(Sum, Mark.Value * KindWeights[Mark.Kind]);
      Inc(Weight, KindWeights[Mark.Kind]);
    end;
  end;
  if Weight = 0 then
    Result := NoMark
  else
    Result := Sum div Weight;
end;

{ The third term counts twice. }
function YearMark(Marks: TMarkBook; Pupil: TPupil; Subject: TSubject): Integer;
var
  Term, Mark, Sum: Integer;
begin
  Sum := 0;
  for Term := 1 to Terms do
  begin
    Mark := TermMark(Marks, Pupil, Subject, Term);
    if Mark = NoMark then
    begin
      Result := NoMark;
      Exit;
    end;
    Inc(Sum, Mark);
    if Term = Terms then
      Inc(Sum, Mark);
  end;
  Result := Sum div (Terms + 1);
end;

{ Weighted with the hours in a week }
function YearAverage(Marks: TMarkBook; Pupil: TPupil; Subjects: TSubjectList): Integer;
var
  I, Mark, Sum, Hours: Integer;
begin
  Sum := 0;
  Hours := 0;
  for I := 0 to Subjects.Count - 1 do
  begin
    if not Pupil.Attends(Subjects[I].Group) then
      Continue;
    Mark := YearMark(Marks, Pupil, Subjects[I]);
    if Mark = NoMark then
    begin
      Result := NoMark;
      Exit;
    end;
    Inc(Sum, Mark * Subjects[I].Hours);
    Inc(Hours, Subjects[I].Hours);
  end;
  if Hours = 0 then
    Result := NoMark
  else
    Result := Sum div Hours;
end;

function OutcomeOf(Marks: TMarkBook; Pupil: TPupil; Subjects: TSubjectList): TOutcome;
var
  I, Failures, Hours: Integer;
begin
  Result := ocIncomplete;
  if YearAverage(Marks, Pupil, Subjects) = NoMark then
    Exit;
  Failures := 0;
  Hours := 0;
  for I := 0 to Subjects.Count - 1 do
    if Pupil.Attends(Subjects[I].Group) then
    begin
      Inc(Hours, Subjects[I].Hours * SchoolWeeks);
      if YearMark(Marks, Pupil, Subjects[I]) < PassMark then
        Inc(Failures);
    end;
  if (Failures > AllowedFailures) or (Pupil.Absences * 100 > Hours * AbsenceLimit) then
    Result := ocRepeats
  else if Failures > 0 then
    Result := ocCouncil
  else
    Result := ocPassed;
end;

end.
