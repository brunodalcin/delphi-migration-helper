unit SmResult;

interface

uses Classes, SmTypes, SmMarks, SmAttend;

type
  TYearResult = class
  public
    Student: TStudent;
    Outcome: TOutcome;
    General: Currency;
    Absences: Integer;
    Place: Integer;
  end;

function JudgeYear(Student: TStudent; Marks: TMarkBook; Attendance: TAttendance): TYearResult;
{ Gives the places in the class, equal averages share a place }
procedure GivePlaces(Results: TList);

implementation

const
  MinimumPercent = 75;

function JudgeYear(Student: TStudent; Marks: TMarkBook; Attendance: TAttendance): TYearResult;
var
  Subjects: TStringList;
  I, Count: Integer;
  Average, Lowest, Sum: Currency;
begin
  Result := TYearResult.Create;
  Result.Student := Student;
  Result.Absences := Attendance.Absences(Student.Number);
  Lowest := 10;
  Sum := 0;
  Count := 0;
  Subjects := TStringList.Create;
  try
    Marks.ListSubjects(Subjects);
    for I := 0 to Subjects.Count - 1 do
      if Marks.YearAverage(Student.Number, Subjects[I], Average) then
      begin
        Sum := Sum + Average;
        Inc(Count);
        if Average < Lowest then
          Lowest := Average;
      end;
  finally
    Subjects.Free;
  end;
  if Count = 0 then
    Exit;
  Result.General := Trunc(Sum * 100) div Count;
  Result.General := Result.General / 100;
  if Attendance.Percent(Student.Number) < MinimumPercent then
    Result.Outcome := otFailedAbsence
  else if Lowest >= PassMark then
    Result.Outcome := otPassed
  else if Lowest >= RecoveryMark then
    Result.Outcome := otRecovery
  else
    Result.Outcome := otFailedMarks;
end;

function CompareResults(Item1, Item2: Pointer): Integer;
var
  A, B: TYearResult;
begin
  A := TYearResult(Item1);
  B := TYearResult(Item2);
  if A.General > B.General then
    Result := -1
  else if A.General < B.General then
    Result := 1
  else
    Result := A.Student.Number - B.Student.Number;
end;

procedure GivePlaces(Results: TList);
var
  I: Integer;
  Current, Before: TYearResult;
begin
  Results.Sort(CompareResults);
  Before := nil;
  for I := 0 to Results.Count - 1 do
  begin
    Current := TYearResult(Results[I]);
    if (Before <> nil) and (Before.General = Current.General) then
      Current.Place := Before.Place
    else
      Current.Place := I + 1;
    Before := Current;
  end;
end;

end.
