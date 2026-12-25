unit ScSubjects;

interface

uses Classes;

type
  TSubject = class
  private
    FCode: string;
    FTitle: string;
    FGroup: Char;
    FHours: Integer;
  public
    property Code: string read FCode;
    property Title: string read FTitle;
    property Group: Char read FGroup;
    property Hours: Integer read FHours;
  end;

  TSubjectList = class
  private
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TSubject;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function Find(const Code: string): TSubject;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TSubject read GetItem; default;
  end;

implementation

uses SysUtils, ScTypes, ScText;

constructor TSubjectList.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TSubjectList.Destroy;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TSubject(FItems[I]).Free;
  FItems.Free;
  inherited Destroy;
end;

function TSubjectList.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TSubjectList.GetItem(Index: Integer): TSubject;
begin
  Result := TSubject(FItems[Index]);
end;

{ code;title;group;hours in a week. The group * is for every pupil. }
procedure TSubjectList.LoadFromFile(const FileName: string);
var
  Rows: TStringList;
  Row, Group: string;
  Subject: TSubject;
  I: Integer;
begin
  Rows := TStringList.Create;
  try
    LoadRows(FileName, Rows);
    for I := 0 to Rows.Count - 1 do
    begin
      Row := Rows[I];
      Subject := TSubject.Create;
      FItems.Add(Subject);
      Subject.FCode := UpperCase(CutField(Row));
      Subject.FTitle := CutField(Row);
      Group := CutField(Row);
      if Length(Group) <> 1 then
        raise ESchoolError.CreateFmt('Subject %s needs one group', [Subject.FCode]);
      Subject.FGroup := Group[1];
      Subject.FHours := StrToInt(CutField(Row));
    end;
  finally
    Rows.Free;
  end;
end;

function TSubjectList.Find(const Code: string): TSubject;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    Result := Items[I];
    if Result.Code = Code then
      Exit;
  end;
  raise ESchoolError.CreateFmt('Subject %s does not exist', [Code]);
end;

end.
