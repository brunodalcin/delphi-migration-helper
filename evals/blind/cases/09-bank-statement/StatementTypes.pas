unit StatementTypes;

interface

uses SysUtils, Classes;

type
  EStatementError = class(Exception);

  TMovement = class
  public
    Date: TDateTime;
    Description: string;
    Cents: Int64;
  end;

  TStatement = class
  private
    FMovements: TList;
    function GetCount: Integer;
    function GetMovement(Index: Integer): TMovement;
  public
    Account: string;
    OpeningCents: Int64;
    ClosingCents: Int64;
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function Add: TMovement;
    function CalculatedCents: Int64;
    property Count: Integer read GetCount;
    property Movements[Index: Integer]: TMovement read GetMovement; default;
  end;

implementation

constructor TStatement.Create;
begin
  inherited Create;
  FMovements := TList.Create;
end;

destructor TStatement.Destroy;
begin
  Clear;
  FMovements.Free;
  inherited Destroy;
end;

procedure TStatement.Clear;
var
  I: Integer;
begin
  for I := 0 to FMovements.Count - 1 do
    TMovement(FMovements[I]).Free;
  FMovements.Clear;
  Account := '';
  OpeningCents := 0;
  ClosingCents := 0;
end;

function TStatement.GetCount: Integer;
begin
  Result := FMovements.Count;
end;

function TStatement.GetMovement(Index: Integer): TMovement;
begin
  Result := TMovement(FMovements[Index]);
end;

function TStatement.Add: TMovement;
begin
  Result := TMovement.Create;
  FMovements.Add(Result);
end;

function TStatement.CalculatedCents: Int64;
var
  I: Integer;
begin
  Result := OpeningCents;
  for I := 0 to Count - 1 do
    Result := Result + Movements[I].Cents;
end;

end.
