unit SmRoll;

interface

uses Classes, SmTypes;

type
  TRoll = class
  private
    FStudents: TList;
    function GetCount: Integer;
    function GetStudent(Index: Integer): TStudent;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function Find(Number: Integer): TStudent;
    function Get(Number: Integer): TStudent;
    procedure ListClass(const Name: string; List: TList);
    procedure ListClasses(Names: TStrings);
    property Count: Integer read GetCount;
    property Students[Index: Integer]: TStudent read GetStudent; default;
  end;

implementation

uses SysUtils, SmText;

constructor TRoll.Create;
begin
  inherited Create;
  FStudents := TList.Create;
end;

destructor TRoll.Destroy;
var
  I: Integer;
begin
  for I := 0 to FStudents.Count - 1 do
    Students[I].Free;
  FStudents.Free;
  inherited Destroy;
end;

function TRoll.GetCount: Integer;
begin
  Result := FStudents.Count;
end;

function TRoll.GetStudent(Index: Integer): TStudent;
begin
  Result := TStudent(FStudents[Index]);
end;

{ number;name;class;birth;guardian }
procedure TRoll.LoadFromFile(const FileName: string);
var
  Lines, Fields: TStringList;
  I: Integer;
  Student: TStudent;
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
      if Fields.Count < 5 then
        raise ESchoolError.CreateFmt('Line %d of the roll is not complete', [I + 1]);
      if Find(StrToInt(Fields[0])) <> nil then
        raise ESchoolError.CreateFmt('Student %s is there twice', [Fields[0]]);
      Student := TStudent.Create;
      FStudents.Add(Student);
      Student.Number := StrToInt(Fields[0]);
      Student.Name := Fields[1];
      Student.Group := UpperCase(Fields[2]);
      Student.Birth := ParseDay(Fields[3]);
      Student.Guardian := Fields[4];
    end;
  finally
    Fields.Free;
    Lines.Free;
  end;
end;

function TRoll.Find(Number: Integer): TStudent;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Count - 1 do
    if Students[I].Number = Number then
    begin
      Result := Students[I];
      Exit;
    end;
end;

function TRoll.Get(Number: Integer): TStudent;
begin
  Result := Find(Number);
  if Result = nil then
    raise ESchoolError.CreateFmt('There is no student %d', [Number]);
end;

function CompareNumbers(Item1, Item2: Pointer): Integer;
begin
  Result := TStudent(Item1).Number - TStudent(Item2).Number;
end;

procedure TRoll.ListClass(const Name: string; List: TList);
var
  I: Integer;
begin
  List.Clear;
  for I := 0 to Count - 1 do
    if SameText(Students[I].Group, Name) then
      List.Add(Students[I]);
  List.Sort(CompareNumbers);
end;

procedure TRoll.ListClasses(Names: TStrings);
var
  Sorted: TStringList;
  I: Integer;
begin
  Sorted := TStringList.Create;
  try
    Sorted.Sorted := True;
    Sorted.Duplicates := dupIgnore;
    for I := 0 to Count - 1 do
      Sorted.Add(Students[I].Group);
    Names.Assign(Sorted);
  finally
    Sorted.Free;
  end;
end;

end.
