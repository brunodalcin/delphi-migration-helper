unit ScPupils;

interface

uses SysUtils, Classes;

type
  TPupil = class
  private
    FNumber: Integer;
    FName: string;
    FKlass: string;
    FParent: string;
    FGroups: TSysCharSet;
    FAbsences: Integer;
    procedure SetGroups(const Letters: string);
  public
    function Attends(Group: Char): Boolean;
    property Number: Integer read FNumber;
    property Name: string read FName;
    property Klass: string read FKlass;
    property Parent: string read FParent;
    property Absences: Integer read FAbsences write FAbsences;
  end;

  TPupilList = class
  private
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TPupil;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    procedure LoadAbsences(const FileName: string);
    function Find(Number: Integer): TPupil;
    function CountIn(const Klass: string): Integer;
    procedure ListClasses(Names: TStrings);
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TPupil read GetItem; default;
  end;

implementation

uses ScTypes, ScText;

const
  EveryGroup = '*';

{ The letters of the optional courses that the pupil has chosen, such as "ACF" }
procedure TPupil.SetGroups(const Letters: string);
var
  I: Integer;
begin
  FGroups := [EveryGroup];
  for I := 1 to Length(Letters) do
    if Letters[I] in ['A'..'Z'] then
      Include(FGroups, AnsiChar(Letters[I]))
    else
      raise ESchoolError.CreateFmt('Pupil %d: "%s" is not a group', [FNumber, Letters[I]]);
end;

function TPupil.Attends(Group: Char): Boolean;
begin
  Result := CharInSet(Group, FGroups);
end;

constructor TPupilList.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TPupilList.Destroy;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TPupil(FItems[I]).Free;
  FItems.Free;
  inherited Destroy;
end;

function TPupilList.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TPupilList.GetItem(Index: Integer): TPupil;
begin
  Result := TPupil(FItems[Index]);
end;

{ number;name;class;parent;groups }
procedure TPupilList.LoadFromFile(const FileName: string);
var
  Rows: TStringList;
  Row: string;
  Pupil: TPupil;
  I: Integer;
begin
  Rows := TStringList.Create;
  try
    LoadRows(FileName, Rows);
    for I := 0 to Rows.Count - 1 do
    begin
      Row := Rows[I];
      Pupil := TPupil.Create;
      FItems.Add(Pupil);
      Pupil.FNumber := StrToInt(CutField(Row));
      Pupil.FName := CutField(Row);
      Pupil.FKlass := UpperCase(CutField(Row));
      Pupil.FParent := CutField(Row);
      Pupil.SetGroups(CutField(Row));
    end;
  finally
    Rows.Free;
  end;
end;

{ number;hours, any number of lines for each pupil }
procedure TPupilList.LoadAbsences(const FileName: string);
var
  Rows: TStringList;
  Row: string;
  Pupil: TPupil;
  I: Integer;
begin
  Rows := TStringList.Create;
  try
    LoadRows(FileName, Rows);
    for I := 0 to Rows.Count - 1 do
    begin
      Row := Rows[I];
      Pupil := Find(StrToInt(CutField(Row)));
      Pupil.Absences := Pupil.Absences + StrToInt(CutField(Row));
    end;
  finally
    Rows.Free;
  end;
end;

function TPupilList.Find(Number: Integer): TPupil;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    Result := Items[I];
    if Result.Number = Number then
      Exit;
  end;
  raise ESchoolError.CreateFmt('Pupil %d is not in the list', [Number]);
end;

function TPupilList.CountIn(const Klass: string): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    if Items[I].Klass = Klass then
      Inc(Result);
end;

procedure TPupilList.ListClasses(Names: TStrings);
var
  I: Integer;
begin
  Names.Clear;
  for I := 0 to Count - 1 do
    if Names.IndexOf(Items[I].Klass) < 0 then
      Names.Add(Items[I].Klass);
end;

end.
