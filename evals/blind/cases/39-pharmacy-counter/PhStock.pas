unit PhStock;

interface

uses Classes, PhTypes;

type
  TBatch = class
  public
    DrugCode: Integer;
    Number: string;
    Expiry: TDateTime;
    Quantity: Integer;
  end;

  TTaken = record
    Batch: string;
    Expiry: TDateTime;
    Quantity: Integer;
  end;

  TTakenList = array of TTaken;

  TStock = class
  private
    FBatches: TList;
    function GetBatch(Index: Integer): TBatch;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    procedure AddBatch(DrugCode: Integer; const Number: string; Expiry: TDateTime;
      Quantity: Integer);
    function Balance(DrugCode: Integer; Day: TDateTime): Integer;
    function Take(DrugCode, Quantity: Integer; Day: TDateTime): TTakenList;
    function ExpiringUntil(Day: TDateTime): Integer;
    property Batches[Index: Integer]: TBatch read GetBatch;
  end;

implementation

uses SysUtils, PhText, PhDates;

constructor TStock.Create;
begin
  inherited Create;
  FBatches := TList.Create;
end;

destructor TStock.Destroy;
var
  I: Integer;
begin
  for I := 0 to FBatches.Count - 1 do
    Batches[I].Free;
  FBatches.Free;
  inherited Destroy;
end;

function TStock.GetBatch(Index: Integer): TBatch;
begin
  Result := TBatch(FBatches[Index]);
end;

{ What expires first comes first; with the same date, the number of the batch decides }
function CompareBatches(Item1, Item2: Pointer): Integer;
var
  A, B: TBatch;
begin
  A := TBatch(Item1);
  B := TBatch(Item2);
  Result := A.DrugCode - B.DrugCode;
  if Result = 0 then
    Result := Trunc(A.Expiry) - Trunc(B.Expiry);
  if Result = 0 then
    Result := CompareStr(A.Number, B.Number);
end;

procedure TStock.AddBatch(DrugCode: Integer; const Number: string; Expiry: TDateTime;
  Quantity: Integer);
var
  Batch: TBatch;
begin
  if Quantity < 0 then
    raise EPharmacyError.Create('Quantity below zero');
  Batch := TBatch.Create;
  Batch.DrugCode := DrugCode;
  Batch.Number := Number;
  Batch.Expiry := Expiry;
  Batch.Quantity := Quantity;
  FBatches.Add(Batch);
  FBatches.Sort(CompareBatches);
end;

procedure TStock.LoadFromFile(const FileName: string);
var
  F: TextFile;
  Line, Number: string;
  Code: Integer;
  Expiry: TDateTime;
begin
  AssignFile(F, FileName);
  Reset(F);
  try
    while not Eof(F) do
    begin
      Readln(F, Line);
      if Trim(Line) = '' then
        Continue;
      Code := StrToInt(NextField(Line, ';'));
      Number := NextField(Line, ';');
      Expiry := ParseExpiry(NextField(Line, ';'));
      AddBatch(Code, Number, Expiry, StrToInt(NextField(Line, ';')));
    end;
  finally
    CloseFile(F);
  end;
end;

function TStock.Balance(DrugCode: Integer; Day: TDateTime): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to FBatches.Count - 1 do
    if (Batches[I].DrugCode = DrugCode) and (Batches[I].Expiry >= Day) then
      Inc(Result, Batches[I].Quantity);
end;

function TStock.Take(DrugCode, Quantity: Integer; Day: TDateTime): TTakenList;
var
  I, N, Count: Integer;
begin
  Result := nil;
  if Balance(DrugCode, Day) < Quantity then
    raise EPharmacyError.CreateFmt('Not enough stock of drug %d', [DrugCode]);
  Count := 0;
  for I := 0 to FBatches.Count - 1 do
  begin
    if Quantity = 0 then
      Break;
    if (Batches[I].DrugCode <> DrugCode) or (Batches[I].Expiry < Day) or
      (Batches[I].Quantity = 0) then
      Continue;
    N := Batches[I].Quantity;
    if N > Quantity then
      N := Quantity;
    Dec(Batches[I].Quantity, N);
    Dec(Quantity, N);
    Inc(Count);
    SetLength(Result, Count);
    Result[Count - 1].Batch := Batches[I].Number;
    Result[Count - 1].Expiry := Batches[I].Expiry;
    Result[Count - 1].Quantity := N;
  end;
end;

function TStock.ExpiringUntil(Day: TDateTime): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to FBatches.Count - 1 do
    if (Batches[I].Quantity > 0) and (Batches[I].Expiry <= Day) then
      Inc(Result);
end;

end.
