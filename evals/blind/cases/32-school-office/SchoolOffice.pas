unit SchoolOffice;

interface

procedure OpenYear(const School: string; SchoolYear: Integer);
procedure CloseYear;
procedure LoadPupils(const FileName: string);
procedure LoadSubjects(const FileName: string);
procedure LoadMarks(const FileName: string);
procedure LoadAbsences(const FileName: string);
function PupilAverage(PupilNumber: Integer): string;
function PupilOutcome(PupilNumber: Integer): string;
function PupilPlace(PupilNumber: Integer): Integer;
function ReportCard(PupilNumber: Integer): string;
function ClassList(const Klass: string): string;
function ParentLetter(PupilNumber: Integer; const Remark: string): string;
procedure SaveLetter(PupilNumber: Integer; const Remark, FileName: string);
function DiplomaOf(PupilNumber: Integer): string;
function CheckDiploma(const Number, Name: string): Boolean;
function ArchiveYear(const FileName: string): Integer;
function ArchiveText(const FileName: string; PupilNumber: Integer): string;

implementation

uses SysUtils, Classes, ScTypes, ScText, ScPupils, ScSubjects, ScMarks, ScAverages, ScRank,
  ScReport, ScLetters, ScDiploma, ScArchive;

var
  SchoolName: string;
  YearNumber: Integer;
  Pupils: TPupilList;
  Subjects: TSubjectList;
  Marks: TMarkBook;

procedure NeedOpen;
begin
  if Pupils = nil then
    raise ESchoolError.Create('No school year is open');
end;

procedure CloseYear;
begin
  FreeAndNil(Marks);
  FreeAndNil(Subjects);
  FreeAndNil(Pupils);
end;

procedure OpenYear(const School: string; SchoolYear: Integer);
begin
  CloseYear;
  SchoolName := School;
  YearNumber := SchoolYear;
  Pupils := TPupilList.Create;
  Subjects := TSubjectList.Create;
  Marks := TMarkBook.Create;
end;

procedure LoadPupils(const FileName: string);
begin
  NeedOpen;
  Pupils.LoadFromFile(FileName);
end;

procedure LoadSubjects(const FileName: string);
begin
  NeedOpen;
  Subjects.LoadFromFile(FileName);
end;

procedure LoadMarks(const FileName: string);
begin
  NeedOpen;
  Marks.LoadFromFile(FileName, Pupils, Subjects);
end;

procedure LoadAbsences(const FileName: string);
begin
  NeedOpen;
  Pupils.LoadAbsences(FileName);
end;

function PupilAverage(PupilNumber: Integer): string;
begin
  NeedOpen;
  Result := MarkText(YearAverage(Marks, Pupils.Find(PupilNumber), Subjects));
end;

function PupilOutcome(PupilNumber: Integer): string;
begin
  NeedOpen;
  Result := OutcomeNames[OutcomeOf(Marks, Pupils.Find(PupilNumber), Subjects)];
end;

function RankingOf(const Klass: string): TRanking;
begin
  Result := BuildRanking(Klass, Pupils, Subjects, Marks);
end;

function PupilPlace(PupilNumber: Integer): Integer;
var
  Pupil: TPupil;
begin
  NeedOpen;
  Pupil := Pupils.Find(PupilNumber);
  Result := PlaceOf(RankingOf(Pupil.Klass), Pupil);
end;

function ReportCard(PupilNumber: Integer): string;
var
  Lines: TStringList;
begin
  NeedOpen;
  Lines := TStringList.Create;
  try
    PrintReportCard(Lines, SchoolName, Pupils.Find(PupilNumber), Subjects, Marks);
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

function ClassList(const Klass: string): string;
var
  Lines: TStringList;
begin
  NeedOpen;
  Lines := TStringList.Create;
  try
    PrintClassList(Lines, UpperCase(Klass), RankingOf(UpperCase(Klass)));
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

function ParentLetter(PupilNumber: Integer; const Remark: string): string;
var
  Data: TLetterData;
begin
  NeedOpen;
  Data.School := SchoolName;
  Data.Pupil := Pupils.Find(PupilNumber);
  Data.Outcome := OutcomeOf(Marks, Data.Pupil, Subjects);
  Data.Average := YearAverage(Marks, Data.Pupil, Subjects);
  Data.Place := PupilPlace(PupilNumber);
  Data.ClassSize := Pupils.CountIn(Data.Pupil.Klass);
  Data.Remark := Remark;
  Result := BuildLetter(Data);
end;

procedure SaveLetter(PupilNumber: Integer; const Remark, FileName: string);
var
  F: TextFile;
begin
  AssignFile(F, FileName);
  Rewrite(F);
  try
    Write(F, ParentLetter(PupilNumber, Remark));
  finally
    CloseFile(F);
  end;
end;

function DiplomaOf(PupilNumber: Integer): string;
var
  Pupil: TPupil;
begin
  NeedOpen;
  Pupil := Pupils.Find(PupilNumber);
  if OutcomeOf(Marks, Pupil, Subjects) <> ocPassed then
    raise ESchoolError.CreateFmt('%s has not passed', [Pupil.Name]);
  Result := DiplomaNumber(YearNumber, PupilNumber, Pupil.Name);
end;

function CheckDiploma(const Number, Name: string): Boolean;
begin
  Result := IsGenuine(Number, Name);
end;

{ Returns the number of pupils that went to the archive. }
function ArchiveYear(const FileName: string): Integer;
var
  Klasses: TStringList;
  Results: TYearResults;
  Ranking: TRanking;
  I, J: Integer;
begin
  NeedOpen;
  Result := 0;
  Klasses := TStringList.Create;
  try
    Pupils.ListClasses(Klasses);
    for I := 0 to Klasses.Count - 1 do
    begin
      Ranking := RankingOf(Klasses[I]);
      SetLength(Results, Length(Ranking));
      for J := 0 to High(Ranking) do
      begin
        Results[J].SchoolYear := YearNumber;
        Results[J].Number := Ranking[J].Pupil.Number;
        Results[J].Name := Ranking[J].Pupil.Name;
        Results[J].Klass := Klasses[I];
        Results[J].Outcome := OutcomeOf(Marks, Ranking[J].Pupil, Subjects);
        Results[J].Average := Ranking[J].Average;
        Results[J].Place := Ranking[J].Place;
      end;
      AppendResults(FileName, Results);
      Inc(Result, Length(Results));
    end;
  finally
    Klasses.Free;
  end;
end;

function ArchiveText(const FileName: string; PupilNumber: Integer): string;
var
  Results: TYearResults;
  I: Integer;
begin
  Result := '';
  Results := ReadResults(FileName, PupilNumber);
  for I := 0 to High(Results) do
    Result := Result + Format('%d %s %s: %s, place %d, %s'#13#10, [Results[I].SchoolYear,
      Results[I].Klass, Results[I].Name, MarkText(Results[I].Average), Results[I].Place,
      OutcomeNames[Results[I].Outcome]]);
end;

initialization

finalization
  CloseYear;

end.
