unit CbHall;

interface

uses CbTypes;

type
  { The seats of a room for one show }
  THall = class
  private
    FName: string;
    FRows: Integer;
    FStates: array[1..MaxRows, 1..MaxSeats] of TSeatState;
    FKinds: array[1..MaxRows, 1..MaxSeats] of TSeatKind;
    function GetState(Row, Number: Integer): TSeatState;
    procedure SetState(Row, Number: Integer; Value: TSeatState);
    function GetKind(Row, Number: Integer): TSeatKind;
  public
    constructor Create(const AName: string);
    procedure LoadPlan(const FileName: string);
    procedure CopyPlan(Other: THall);
    function CountIn(State: TSeatState): Integer;
    { True when one free seat alone would stay beside these }
    function LeavesSingle(const Seats: TSeats): Boolean;
    property Name: string read FName;
    property Rows: Integer read FRows;
    property States[Row, Number: Integer]: TSeatState read GetState write SetState;
    property Kinds[Row, Number: Integer]: TSeatKind read GetKind;
  end;

implementation

uses SysUtils, Classes;

constructor THall.Create(const AName: string);
begin
  inherited Create;
  FName := AName;
end;

function THall.GetState(Row, Number: Integer): TSeatState;
begin
  Result := ssNone;
  if (Row >= 1) and (Row <= MaxRows) and (Number >= 1) and (Number <= MaxSeats) then
    Result := FStates[Row, Number];
end;

procedure THall.SetState(Row, Number: Integer; Value: TSeatState);
begin
  if GetState(Row, Number) = ssNone then
    raise ECinemaError.CreateFmt('There is no seat %s', [SeatName(SeatOf(Row, Number))]);
  FStates[Row, Number] := Value;
end;

function THall.GetKind(Row, Number: Integer): TSeatKind;
begin
  Result := skNormal;
  if GetState(Row, Number) <> ssNone then
    Result := FKinds[Row, Number];
end;

{ One line for each row: o is a seat, w a place for a wheelchair, s a sofa, x a broken seat
  and a point is the floor }
procedure THall.LoadPlan(const FileName: string);
var
  Lines: TStringList;
  Row, I: Integer;
begin
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    if (Lines.Count = 0) or (Lines.Count > MaxRows) then
      raise ECinemaError.CreateFmt('Wrong plan of the room %s', [FName]);
    FRows := Lines.Count;
    for Row := 1 to FRows do
      for I := 1 to Length(Lines[Row - 1]) do
      begin
        if I > MaxSeats then
          raise ECinemaError.CreateFmt('Row %d is too long', [Row]);
        FStates[Row, I] := ssFree;
        FKinds[Row, I] := skNormal;
        case Lines[Row - 1][I] of
          'o': ;
          'w': FKinds[Row, I] := skWheelchair;
          's': FKinds[Row, I] := skSofa;
          'x': FStates[Row, I] := ssBlocked;
          '.': FStates[Row, I] := ssNone;
        else
          raise ECinemaError.CreateFmt('Wrong sign in row %d', [Row]);
        end;
      end;
  finally
    Lines.Free;
  end;
end;

procedure THall.CopyPlan(Other: THall);
begin
  FRows := Other.FRows;
  FStates := Other.FStates;
  FKinds := Other.FKinds;
end;

function THall.CountIn(State: TSeatState): Integer;
var
  R, N: Integer;
begin
  Result := 0;
  for R := 1 to FRows do
    for N := 1 to MaxSeats do
      if FStates[R, N] = State then
        Inc(Result);
end;

function THall.LeavesSingle(const Seats: TSeats): Boolean;
var
  Taken: array[0..MaxSeats + 1] of Boolean;
  I, N, Row: Integer;
begin
  Result := False;
  if Length(Seats) = 0 then
    Exit;
  Row := Seats[0].Row;
  for N := 0 to MaxSeats + 1 do
    Taken[N] := GetState(Row, N) <> ssFree;
  for I := 0 to High(Seats) do
    if Seats[I].Row = Row then
      Taken[Seats[I].Number] := True;
  for I := 0 to High(Seats) do
  begin
    N := Seats[I].Number;
    if (N > 1) and not Taken[N - 1] and Taken[N - 2] and (GetState(Row, N - 2) <> ssNone) then
      Result := True;
    if (N < MaxSeats) and not Taken[N + 1] and Taken[N + 2 - Ord(N = MaxSeats - 1)] and
      (GetState(Row, N + 2) <> ssNone) then
      Result := True;
  end;
end;

end.
