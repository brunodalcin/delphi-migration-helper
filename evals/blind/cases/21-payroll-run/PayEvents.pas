unit PayEvents;

interface

uses Classes, PayTypes;

type
  TEventSide = (esEarning, esDeduction);

  TPayEvent = class
  private
    FCode: Integer;
    FReference: string;
    FAmount: Currency;
  public
    constructor Create(ACode: Integer; const AReference: string; AAmount: Currency);
    function Side: TEventSide;
    function Title: string;
    property Code: Integer read FCode;
    property Reference: string read FReference;
    property Amount: Currency read FAmount;
  end;

  TEventList = class
  private
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TPayEvent;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(Code: Integer; const Reference: string; Amount: Currency);
    procedure Clear;
    function Total(Side: TEventSide): Currency;
    function Net: Currency;
    function InsuranceBase: Currency;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TPayEvent read GetItem; default;
  end;

const
  evSalary = 101;
  evOvertime = 110;
  evNight = 111;
  evWeeklyRest = 120;
  evFamily = 130;
  evInsurance = 501;
  evIncomeTax = 502;
  evAdvance = 510;
  evAbsence = 520;

implementation

uses SysUtils;

type
  TEventInfo = record
    Code: Integer;
    Title: string;
    Taxed: Boolean;
  end;

const
  EventTable: array[0..8] of TEventInfo = (
    (Code: evSalary; Title: 'Salary'; Taxed: True),
    (Code: evOvertime; Title: 'Overtime 50%'; Taxed: True),
    (Code: evNight; Title: 'Night work 20%'; Taxed: True),
    (Code: evWeeklyRest; Title: 'Weekly rest on overtime'; Taxed: True),
    (Code: evFamily; Title: 'Family allowance'; Taxed: False),
    (Code: evInsurance; Title: 'Social insurance'; Taxed: False),
    (Code: evIncomeTax; Title: 'Income tax'; Taxed: False),
    (Code: evAdvance; Title: 'Advance'; Taxed: False),
    (Code: evAbsence; Title: 'Absences'; Taxed: True));

function EventInfo(Code: Integer): TEventInfo;
var
  I: Integer;
begin
  for I := Low(EventTable) to High(EventTable) do
    if EventTable[I].Code = Code then
    begin
      Result := EventTable[I];
      Exit;
    end;
  raise EPayError.CreateFmt('Event %d is not in the table', [Code]);
end;

constructor TPayEvent.Create(ACode: Integer; const AReference: string; AAmount: Currency);
begin
  inherited Create;
  EventInfo(ACode);
  FCode := ACode;
  FReference := AReference;
  FAmount := AAmount;
end;

function TPayEvent.Side: TEventSide;
begin
  if FCode < 500 then
    Result := esEarning
  else
    Result := esDeduction;
end;

function TPayEvent.Title: string;
begin
  Result := EventInfo(FCode).Title;
end;

constructor TEventList.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TEventList.Destroy;
begin
  Clear;
  FItems.Free;
  inherited Destroy;
end;

function TEventList.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TEventList.GetItem(Index: Integer): TPayEvent;
begin
  Result := TPayEvent(FItems[Index]);
end;

procedure TEventList.Add(Code: Integer; const Reference: string; Amount: Currency);
begin
  if Amount = 0 then
    Exit;
  FItems.Add(TPayEvent.Create(Code, Reference, Amount));
end;

procedure TEventList.Clear;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TPayEvent(FItems[I]).Free;
  FItems.Clear;
end;

function TEventList.Total(Side: TEventSide): Currency;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    if Items[I].Side = Side then
      Result := Result + Items[I].Amount;
end;

function TEventList.Net: Currency;
begin
  Result := Total(esEarning) - Total(esDeduction);
end;

function TEventList.InsuranceBase: Currency;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    if EventInfo(Items[I].Code).Taxed then
      if Items[I].Side = esEarning then
        Result := Result + Items[I].Amount
      else
        Result := Result - Items[I].Amount;
end;

end.
