unit PayTypes;

interface

uses SysUtils, Classes;

type
  EPayError = class(Exception);

  TPayItem = class
  public
    Code: Integer;
    Text: string;
    Value: Currency;
  end;

  TPaySlip = class
  private
    FEmployee: string;
    FJob: string;
    FRegistration: Integer;
    FMonth: TDateTime;
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TPayItem;
  public
    constructor Create(ARegistration: Integer; const AEmployee, AJob: string; AMonth: TDateTime);
    destructor Destroy; override;
    procedure Add(Code: Integer; const Text: string; Value: Currency);
    function Earnings: Currency;
    function Deductions: Currency;
    property Registration: Integer read FRegistration;
    property Employee: string read FEmployee;
    property Job: string read FJob;
    property Month: TDateTime read FMonth;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TPayItem read GetItem; default;
  end;

implementation

constructor TPaySlip.Create(ARegistration: Integer; const AEmployee, AJob: string;
  AMonth: TDateTime);
begin
  inherited Create;
  FRegistration := ARegistration;
  FEmployee := AEmployee;
  FJob := AJob;
  FMonth := AMonth;
  FItems := TList.Create;
end;

destructor TPaySlip.Destroy;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TPayItem(FItems[I]).Free;
  FItems.Free;
  inherited Destroy;
end;

function TPaySlip.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TPaySlip.GetItem(Index: Integer): TPayItem;
begin
  Result := TPayItem(FItems[Index]);
end;

procedure TPaySlip.Add(Code: Integer; const Text: string; Value: Currency);
var
  Item: TPayItem;
begin
  if Value = 0 then
    raise EPayError.CreateFmt('Item %d without a value', [Code]);
  Item := TPayItem.Create;
  Item.Code := Code;
  Item.Text := Text;
  Item.Value := Value;
  FItems.Add(Item);
end;

function TPaySlip.Earnings: Currency;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    if Items[I].Value > 0 then
      Result := Result + Items[I].Value;
end;

function TPaySlip.Deductions: Currency;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    if Items[I].Value < 0 then
      Result := Result - Items[I].Value;
end;

end.
