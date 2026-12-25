unit SmMarks;

interface

uses Classes;

type
  TMark = class
  public
    Student: Integer;
    Subject: string;
    Term: Integer;
    Value: Currency;
    Weight: Integer;
  end;

  TMarkBook = class
  private
    FMarks: TList;
    function GetMark(Index: Integer): TMark;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(Student: Integer; const Subject: string; Term: Integer; Value: Currency;
      Weight: Integer);
    procedure LoadFromFile(const FileName: string);
    procedure ListSubjects(Names: TStrings);
    { False when the student has no mark there }
    function TermAverage(Student: Integer; const Subject: string; Term: Integer;
      var Average: Currency): Boolean;
    function YearAverage(Student: Integer; const Subject: string; var Average: Currency): Boolean;
  end;

implementation

uses SysUtils, SmTypes, SmText;

const
  Tiny = 1E-15;

constructor TMarkBook.Create;
begin
  inherited Create;
  FMarks := TList.Create;
end;

destructor TMarkBook.Destroy;
var
  I: Integer;
begin
  for I := 0 to FMarks.Count - 1 do
    GetMark(I).Free;
  FMarks.Free;
  inherited Destroy;
end;

function TMarkBook.GetMark(Index: Integer): TMark;
begin
  Result := TMark(FMarks[Index]);
end;

procedure TMarkBook.Add(Student: Integer; const Subject: string; Term: Integer; Value: Currency;
  Weight: Integer);
var
  Mark: TMark;
begin
  if (Term < 1) or (Term > TermCount) then
    raise ESchoolError.CreateFmt('There is no term %d', [Term]);
  if Weight < 1 then
    raise ESchoolError.Create('A mark needs a weight');
  Mark := TMark.Create;
  Mark.Student := Student;
  Mark.Subject := Subject;
  Mark.Term := Term;
  Mark.Value := Value;
  Mark.Weight := Weight;
  FMarks.Add(Mark);
end;

{ student;subject;term;mark;weight }
procedure TMarkBook.LoadFromFile(const FileName: string);
var
  Lines, Fields: TStringList;
  I, Weight: Integer;
begin
  Lines := TStringList.Create;
  Fields := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      if Trim(Lines[I]) = '' then
        Continue;
      SplitFields(Lines[I], Fields);
      if Fields.Count < 4 then
        raise ESchoolError.CreateFmt('Line %d of the marks is not complete', [I + 1]);
      Weight := 1;
      if Fields.Count > 4 then
        Weight := StrToInt(Fields[4]);
      Add(StrToInt(Fields[0]), Fields[1], StrToInt(Fields[2]), ParseMark(Fields[3]), Weight);
    end;
  finally
    Fields.Free;
    Lines.Free;
  end;
end;

procedure TMarkBook.ListSubjects(Names: TStrings);
var
  Sorted: TStringList;
  I: Integer;
begin
  Sorted := TStringList.Create;
  try
    Sorted.Sorted := True;
    Sorted.Duplicates := dupIgnore;
    for I := 0 to FMarks.Count - 1 do
      Sorted.Add(GetMark(I).Subject);
    Names.Assign(Sorted);
  finally
    Sorted.Free;
  end;
end;

{ One decimal, and the rest is dropped: the school never rounds a mark up }
function DropRest(Sum: Extended; Count: Integer): Currency;
var
  Average: Extended;
begin
  Average := Sum / Count;
  Result := Trunc(Average * 10 + Tiny);
  Result := Result / 10;
end;

function TMarkBook.TermAverage(Student: Integer; const Subject: string; Term: Integer;
  var Average: Currency): Boolean;
var
  I, Weights: Integer;
  Sum: Extended;
begin
  Sum := 0;
  Weights := 0;
  for I := 0 to FMarks.Count - 1 do
    if (GetMark(I).Student = Student) and (GetMark(I).Term = Term) and
      AnsiSameText(GetMark(I).Subject, Subject) then
    begin
      Sum := Sum + GetMark(I).Value * GetMark(I).Weight;
      Inc(Weights, GetMark(I).Weight);
    end;
  Result := Weights > 0;
  if Result then
    Average := DropRest(Sum, Weights);
end;

function TMarkBook.YearAverage(Student: Integer; const Subject: string;
  var Average: Currency): Boolean;
var
  Term, Count: Integer;
  Value: Currency;
  Sum: Extended;
begin
  Sum := 0;
  Count := 0;
  for Term := 1 to TermCount do
    if TermAverage(Student, Subject, Term, Value) then
    begin
      Sum := Sum + Value;
      Inc(Count);
    end;
  Result := Count > 0;
  if Result then
    Average := DropRest(Sum, Count);
end;

end.
