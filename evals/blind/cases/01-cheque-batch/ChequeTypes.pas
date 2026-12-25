unit ChequeTypes;

interface

uses SysUtils, Classes;

type
  EChequeError = class(Exception);

  TCheque = class
  private
    FNumber: Integer;
    FPayee: string;
    FBranch: string;
    FAmount: Currency;
  public
    constructor Create(ANumber: Integer; const APayee, ABranch: string; AAmount: Currency);
    property Number: Integer read FNumber;
    property Payee: string read FPayee;
    property Branch: string read FBranch;
    property Amount: Currency read FAmount;
  end;

  TChequeList = class
  private
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TCheque;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(Cheque: TCheque);
    procedure Clear;
    function FindNumber(Number: Integer): Integer;
    function Total: Currency;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TCheque read GetItem; default;
  end;

const
  MaxPayee = 29;
  BranchSize = 4;

implementation

constructor TCheque.Create(ANumber: Integer; const APayee, ABranch: string; AAmount: Currency);
begin
  inherited Create;
  if AAmount <= 0 then
    raise EChequeError.Create('Cheque amount must be positive');
  if Length(ABranch) <> BranchSize then
    raise EChequeError.CreateFmt('Invalid branch %s', [ABranch]);
  FNumber := ANumber;
  FPayee := Copy(Trim(APayee), 1, MaxPayee);
  FBranch := ABranch;
  FAmount := AAmount;
end;

constructor TChequeList.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TChequeList.Destroy;
begin
  Clear;
  FItems.Free;
  inherited Destroy;
end;

function TChequeList.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TChequeList.GetItem(Index: Integer): TCheque;
begin
  Result := TCheque(FItems[Index]);
end;

procedure TChequeList.Add(Cheque: TCheque);
begin
  if FindNumber(Cheque.Number) >= 0 then
  begin
    Cheque.Free;
    raise EChequeError.Create('Cheque already in the batch');
  end;
  FItems.Add(Cheque);
end;

procedure TChequeList.Clear;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TCheque(FItems[I]).Free;
  FItems.Clear;
end;

function TChequeList.FindNumber(Number: Integer): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to Count - 1 do
    if Items[I].Number = Number then
    begin
      Result := I;
      Exit;
    end;
end;

function TChequeList.Total: Currency;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    Result := Result + Items[I].Amount;
end;

end.
