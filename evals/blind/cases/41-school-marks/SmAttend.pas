unit SmAttend;

interface

uses Classes;

type
  { One character for each day of school: P present, A absent, J absent with a reason, L late }
  TAttendance = class
  private
    FDays: TStringList;
  public
    constructor Create;
    destructor Destroy; override;
    procedure AddDays(Student: Integer; const Marks: string);
    function DaysOf(Student: Integer): string;
    function Absences(Student: Integer): Integer;
    function Percent(Student: Integer): Integer;
  end;

implementation

uses SysUtils, SmTypes;

const
  LatesForAbsence = 3;

constructor TAttendance.Create;
begin
  inherited Create;
  FDays := TStringList.Create;
end;

destructor TAttendance.Destroy;
begin
  FDays.Free;
  inherited Destroy;
end;

procedure TAttendance.AddDays(Student: Integer; const Marks: string);
var
  I: Integer;
begin
  for I := 1 to Length(Marks) do
    if not (Marks[I] in ['P', 'A', 'J', 'L']) then
      raise ESchoolError.CreateFmt('Wrong attendance: %s', [Marks[I]]);
  FDays.Values[IntToStr(Student)] := FDays.Values[IntToStr(Student)] + Marks;
end;

function TAttendance.DaysOf(Student: Integer): string;
begin
  Result := FDays.Values[IntToStr(Student)];
end;

{ Three times late count as one absence }
function TAttendance.Absences(Student: Integer): Integer;
var
  Days: string;
  I, Late: Integer;
begin
  Result := 0;
  Late := 0;
  Days := DaysOf(Student);
  for I := 1 to Length(Days) do
    case Days[I] of
      'A': Inc(Result);
      'L': Inc(Late);
    end;
  Inc(Result, Late div LatesForAbsence);
end;

function TAttendance.Percent(Student: Integer): Integer;
var
  Total: Integer;
begin
  Total := Length(DaysOf(Student));
  if Total = 0 then
    Result := 100
  else
    Result := (Total - Absences(Student)) * 100 div Total;
end;

end.
