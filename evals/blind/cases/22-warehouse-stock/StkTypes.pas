unit StkTypes;

interface

uses SysUtils, Classes;

type
  EStockError = class(Exception);

  TMoveKind = (mkReceive, mkIssue, mkAdjust);

  TStockMove = class
  public
    Kind: TMoveKind;
    Day: TDateTime;
    Quantity: Currency;    { negative when it leaves the stock }
    Cost: Currency;        { of one unit }
    Document: string;
  end;

  TStockItem = class
  private
    FCode: string;
    FDescription: string;
    FMeasure: Integer;
    FMinimum: Currency;
    FMoves: TList;
    function GetMove(Index: Integer): TStockMove;
    function GetMoveCount: Integer;
  public
    constructor Create(const ACode, ADescription: string; AMeasure: Integer; AMinimum: Currency);
    destructor Destroy; override;
    function AddMove(Kind: TMoveKind; Day: TDateTime; Quantity, Cost: Currency;
      const Document: string): TStockMove;
    function Balance: Currency;
    function LastDay: TDateTime;
    property Code: string read FCode;
    property Description: string read FDescription;
    property Measure: Integer read FMeasure;
    property Minimum: Currency read FMinimum;
    property MoveCount: Integer read GetMoveCount;
    property Moves[Index: Integer]: TStockMove read GetMove;
  end;

const
  CodeSize = 13;

implementation

constructor TStockItem.Create(const ACode, ADescription: string; AMeasure: Integer;
  AMinimum: Currency);
begin
  inherited Create;
  FMoves := TList.Create;
  if (ACode = '') or (Length(ACode) > CodeSize) then
    raise EStockError.CreateFmt('Invalid item code "%s"', [ACode]);
  if Trim(ADescription) = '' then
    raise EStockError.CreateFmt('Item %s has no description', [ACode]);
  FCode := ACode;
  FDescription := Trim(ADescription);
  FMeasure := AMeasure;
  FMinimum := AMinimum;
end;

destructor TStockItem.Destroy;
var
  I: Integer;
begin
  for I := 0 to FMoves.Count - 1 do
    TStockMove(FMoves[I]).Free;
  FMoves.Free;
  inherited Destroy;
end;

function TStockItem.GetMove(Index: Integer): TStockMove;
begin
  Result := TStockMove(FMoves[Index]);
end;

function TStockItem.GetMoveCount: Integer;
begin
  Result := FMoves.Count;
end;

{ Moves stay in the order of the days. In the same day, in the order of arrival. }
function TStockItem.AddMove(Kind: TMoveKind; Day: TDateTime; Quantity, Cost: Currency;
  const Document: string): TStockMove;
var
  Position: Integer;
begin
  if Quantity = 0 then
    raise EStockError.CreateFmt('Item %s: quantity is zero', [FCode]);
  Result := TStockMove.Create;
  Result.Kind := Kind;
  Result.Day := Day;
  Result.Quantity := Quantity;
  Result.Cost := Cost;
  Result.Document := Document;
  Position := FMoves.Count;
  while (Position > 0) and (Moves[Position - 1].Day > Day) do
    Dec(Position);
  FMoves.Insert(Position, Result);
end;

function TStockItem.Balance: Currency;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to MoveCount - 1 do
    Result := Result + Moves[I].Quantity;
end;

function TStockItem.LastDay: TDateTime;
begin
  if MoveCount = 0 then
    Result := 0
  else
    Result := Moves[MoveCount - 1].Day;
end;

end.
