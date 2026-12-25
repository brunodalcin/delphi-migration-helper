unit ScMarks;

interface

uses Classes, ScTypes, ScPupils, ScSubjects;

type
  TMark = class
    Pupil: TPupil;
    Subject: TSubject;
    Term: Integer;
    Kind: TMarkKind;
    Value: Integer;
  end;

  TMarkBook = class
  private
    FMarks: TList;
    function GetCount: Integer;
    function GetMark(Index: Integer): TMark;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string; Pupils: TPupilList; Subjects: TSubjectList);
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TMark read GetMark; default;
  end;

implementation

uses SysUtils, ScText;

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
    TMark(FMarks[I]).Free;
  FMarks.Free;
  inherited Destroy;
end;

function TMarkBook.GetCount: Integer;
begin
  Result := FMarks.Count;
end;

function TMarkBook.GetMark(Index: Integer): TMark;
begin
  Result := TMark(FMarks[Index]);
end;

{ pupil;subject;term;kind;mark }
procedure TMarkBook.LoadFromFile(const FileName: string; Pupils: TPupilList;
  Subjects: TSubjectList);
var
  Rows: TStringList;
  Row, Kind: string;
  Mark: TMark;
  I: Integer;
begin
  Rows := TStringList.Create;
  try
    LoadRows(FileName, Rows);
    for I := 0 to Rows.Count - 1 do
    begin
      Row := Rows[I];
      Mark := TMark.Create;
      FMarks.Add(Mark);
      Mark.Pupil := Pupils.Find(StrToInt(CutField(Row)));
      Mark.Subject := Subjects.Find(UpperCase(CutField(Row)));
      if not Mark.Pupil.Attends(Mark.Subject.Group) then
        raise ESchoolError.CreateFmt('%s does not attend %s', [Mark.Pupil.Name,
          Mark.Subject.Title]);
      Mark.Term := StrToInt(CutField(Row));
      if (Mark.Term < 1) or (Mark.Term > Terms) then
        raise ESchoolError.CreateFmt('There is no term %d', [Mark.Term]);
      Kind := UpperCase(CutField(Row)) + '?';
      Mark.Kind := KindOf(Kind[1]);
      Mark.Value := ParseMark(CutField(Row));
    end;
  finally
    Rows.Free;
  end;
end;

end.
