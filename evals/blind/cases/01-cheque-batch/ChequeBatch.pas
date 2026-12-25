unit ChequeBatch;

interface

procedure ClearBatch;
procedure AddCheque(Number: Integer; const Payee, Branch: string; Amount: Currency);
function BatchCount: Integer;
function BatchTotal: Currency;
function ChequePayee(Number: Integer): string;
function ChequeWords(Number: Integer): string;
procedure SaveBatch(const FileName: string);
procedure LoadBatch(const FileName: string);

implementation

uses ChequeTypes, ChequeFile, NumWords;

const
  WordsWidth = 90;

var
  Batch: TChequeList;

procedure ClearBatch;
begin
  Batch.Clear;
end;

procedure AddCheque(Number: Integer; const Payee, Branch: string; Amount: Currency);
begin
  Batch.Add(TCheque.Create(Number, Payee, Branch, Amount));
end;

function BatchCount: Integer;
begin
  Result := Batch.Count;
end;

function BatchTotal: Currency;
begin
  Result := Batch.Total;
end;

function Find(Number: Integer): TCheque;
var
  Index: Integer;
begin
  Index := Batch.FindNumber(Number);
  if Index < 0 then
    raise EChequeError.CreateFmt('Cheque %d not found', [Number]);
  Result := Batch[Index];
end;

function ChequePayee(Number: Integer): string;
begin
  Result := Find(Number).Payee;
end;

function ChequeWords(Number: Integer): string;
begin
  Result := AmountInWords(Find(Number).Amount);
  Result := UpCase(Result[1]) + Copy(Result, 2, MaxInt);
  if Length(Result) < WordsWidth then
    Result := Result + ' ' + StringOfChar('*', WordsWidth - Length(Result) - 1);
end;

procedure SaveBatch(const FileName: string);
begin
  WriteChequeFile(FileName, Batch);
end;

procedure LoadBatch(const FileName: string);
begin
  Batch.Clear;
  ReadChequeFile(FileName, Batch);
end;

initialization
  Batch := TChequeList.Create;

finalization
  Batch.Free;

end.
