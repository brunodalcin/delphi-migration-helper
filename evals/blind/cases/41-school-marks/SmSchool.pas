unit SmSchool;

interface

procedure OpenYear(const School: string; Year: Integer);
procedure CloseYear;
procedure LoadRoll(const FileName: string);
procedure LoadMarks(const FileName: string);
procedure AddAttendance(Student: Integer; const Days: string);
function StudentCount: Integer;
function ClassList: string;
function TermAverage(Student: Integer; const Subject: string; Term: Integer): Currency;
function YearAverage(Student: Integer; const Subject: string): Currency;
{ Closes the year of every student }
procedure JudgeStudents;
function OutcomeText(Student: Integer): string;
function PlaceInClass(Student: Integer): Integer;
function TableOfClass(const Name: string): string;
procedure SaveReportCards(const ClassName, FileName: string);
procedure AddToBook(const FileName: string);
function BookHistory(const FileName: string; Student: Integer): string;
procedure LoadLetter(const FileName: string);
function LetterPlaces: Integer;
function LetterFor(Student: Integer): string;

implementation

uses SysUtils, Classes, SmTypes, SmText, SmRoll, SmMarks, SmAttend, SmResult, SmBookFile,
  SmLetter, SmRtf, SmReport;

type
  TResultArray = array of TYearResult;

var
  SchoolName: string;
  SchoolYear: Integer;
  Roll: TRoll;
  Marks: TMarkBook;
  Attendance: TAttendance;
  Letter: TLetter;
  Results: TList;

procedure NeedOpen;
begin
  if Roll = nil then
    raise ESchoolError.Create('No year is open');
end;

procedure FreeResults;
var
  I: Integer;
begin
  for I := 0 to Results.Count - 1 do
    TYearResult(Results[I]).Free;
  Results.Clear;
end;

procedure CloseYear;
begin
  FreeResults;
  FreeAndNil(Letter);
  FreeAndNil(Attendance);
  FreeAndNil(Marks);
  FreeAndNil(Roll);
end;

procedure OpenYear(const School: string; Year: Integer);
begin
  CloseYear;
  SchoolName := School;
  SchoolYear := Year;
  Roll := TRoll.Create;
  Marks := TMarkBook.Create;
  Attendance := TAttendance.Create;
  Letter := TLetter.Create;
end;

procedure LoadRoll(const FileName: string);
begin
  NeedOpen;
  Roll.LoadFromFile(FileName);
end;

procedure LoadMarks(const FileName: string);
begin
  NeedOpen;
  Marks.LoadFromFile(FileName);
end;

procedure AddAttendance(Student: Integer; const Days: string);
begin
  NeedOpen;
  Attendance.AddDays(Roll.Get(Student).Number, Days);
end;

function StudentCount: Integer;
begin
  NeedOpen;
  Result := Roll.Count;
end;

function ClassList: string;
var
  Names: TStringList;
begin
  NeedOpen;
  Names := TStringList.Create;
  try
    Roll.ListClasses(Names);
    Result := Names.CommaText;
  finally
    Names.Free;
  end;
end;

function TermAverage(Student: Integer; const Subject: string; Term: Integer): Currency;
begin
  NeedOpen;
  if not Marks.TermAverage(Student, Subject, Term, Result) then
    Result := -1;
end;

function YearAverage(Student: Integer; const Subject: string): Currency;
begin
  NeedOpen;
  if not Marks.YearAverage(Student, Subject, Result) then
    Result := -1;
end;

procedure JudgeStudents;
var
  Names: TStringList;
  Students, OfClass: TList;
  I, J: Integer;
begin
  NeedOpen;
  FreeResults;
  Names := TStringList.Create;
  Students := TList.Create;
  OfClass := TList.Create;
  try
    Roll.ListClasses(Names);
    for I := 0 to Names.Count - 1 do
    begin
      Roll.ListClass(Names[I], Students);
      OfClass.Clear;
      for J := 0 to Students.Count - 1 do
        OfClass.Add(JudgeYear(TStudent(Students[J]), Marks, Attendance));
      GivePlaces(OfClass);
      for J := 0 to OfClass.Count - 1 do
        Results.Add(OfClass[J]);
    end;
  finally
    OfClass.Free;
    Students.Free;
    Names.Free;
  end;
end;

function ResultOf(Student: Integer): TYearResult;
var
  I: Integer;
begin
  for I := 0 to Results.Count - 1 do
  begin
    Result := TYearResult(Results[I]);
    if Result.Student.Number = Student then
      Exit;
  end;
  raise ESchoolError.CreateFmt('Student %d has no result', [Student]);
end;

function OutcomeText(Student: Integer): string;
begin
  Result := OutcomeNames[ResultOf(Student).Outcome];
end;

function PlaceInClass(Student: Integer): Integer;
begin
  Result := ResultOf(Student).Place;
end;

function ResultsOfClass(const Name: string): TResultArray;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Results.Count - 1 do
    if (Name = '') or SameText(TYearResult(Results[I]).Student.Group, Name) then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := TYearResult(Results[I]);
    end;
end;

function TableOfClass(const Name: string): string;
begin
  Result := ClassTable(ResultsOfClass(Name));
end;

procedure SaveReportCards(const ClassName, FileName: string);
var
  Rtf: TRtfWriter;
  List: TResultArray;
  I: Integer;
begin
  List := ResultsOfClass(ClassName);
  Rtf := TRtfWriter.Create('Arial');
  try
    for I := 0 to High(List) do
      WriteReportCard(Rtf, SchoolName, SchoolYear, List[I], Marks);
    Rtf.SaveToFile(FileName);
  finally
    Rtf.Free;
  end;
end;

procedure AddToBook(const FileName: string);
begin
  NeedOpen;
  SaveToBook(FileName, SchoolYear, ResultsOfClass(''));
end;

function BookHistory(const FileName: string; Student: Integer): string;
var
  Entries: TBookEntries;
  I: Integer;
begin
  Result := '';
  Entries := ReadBook(FileName, Student);
  for I := 0 to High(Entries) do
    Result := Result + Format('%d %s: %s'#13#10, [Entries[I].Year, Entries[I].Name,
      OutcomeNames[Entries[I].Outcome]]);
end;

procedure LoadLetter(const FileName: string);
begin
  NeedOpen;
  Letter.LoadFromFile(FileName);
end;

function LetterPlaces: Integer;
begin
  NeedOpen;
  Result := Letter.CountPlaces;
end;

function LetterFor(Student: Integer): string;
var
  Values: TStringList;
  Person: TStudent;
begin
  NeedOpen;
  Person := Roll.Get(Student);
  Values := TStringList.Create;
  try
    Values.Add('name=' + Person.Name);
    Values.Add('class=' + Person.Group);
    Values.Add('guardian=' + Person.Guardian);
    Values.Add('birth=' + DayText(Person.Birth));
    Values.Add('school=' + SchoolName);
    Values.Add('year=' + IntToStr(SchoolYear));
    Values.Add('absences=' + IntToStr(Attendance.Absences(Student)));
    Values.Add('outcome=' + OutcomeText(Student));
    Result := Letter.Merge(Values);
  finally
    Values.Free;
  end;
end;

initialization
  Results := TList.Create;

finalization
  CloseYear;
  Results.Free;

end.
