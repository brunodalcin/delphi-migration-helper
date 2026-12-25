unit CallBill;

interface

uses Classes, CallTypes, CallList;

type
  TKindTotal = record
    Calls: Integer;
    Seconds: Integer;
    Cost: Currency;
  end;

  { The calls of one extension in the period }
  TBill = class
  private
    FExtension: string;
    FOwner: string;
    FCalls: TList;
    FTotals: array[TCallKind] of TKindTotal;
    FLongest: TCall;
    function GetTotal(Kind: TCallKind): TKindTotal;
  public
    constructor Create(const AExtension, AOwner: string);
    destructor Destroy; override;
    procedure Take(Call: TCall);
    procedure Collect(Source: TCallList);
    function Cost: Currency;
    function Seconds: Integer;
    property Extension: string read FExtension;
    property Owner: string read FOwner;
    property Calls: TList read FCalls;
    property Totals[Kind: TCallKind]: TKindTotal read GetTotal;
    property Longest: TCall read FLongest;
  end;

implementation

constructor TBill.Create(const AExtension, AOwner: string);
begin
  inherited Create;
  FExtension := AExtension;
  FOwner := AOwner;
  FCalls := TList.Create;
end;

destructor TBill.Destroy;
begin
  FCalls.Free;
  inherited Destroy;
end;

function TBill.GetTotal(Kind: TCallKind): TKindTotal;
begin
  Result := FTotals[Kind];
end;

procedure TBill.Take(Call: TCall);
begin
  FCalls.Add(Call);
  Inc(FTotals[Call.Kind].Calls);
  Inc(FTotals[Call.Kind].Seconds, Call.Seconds);
  FTotals[Call.Kind].Cost := FTotals[Call.Kind].Cost + Call.Cost;
  if (FLongest = nil) or (Call.Seconds > FLongest.Seconds) then
    FLongest := Call;
end;

procedure TakeCall(Call: TCall; Data: Longint);
begin
  TBill(Data).Take(Call);
end;

procedure TBill.Collect(Source: TCallList);
begin
  Source.ForExtension(FExtension, TakeCall, Longint(Self));
end;

function TBill.Cost: Currency;
var
  Kind: TCallKind;
begin
  Result := 0;
  for Kind := Low(TCallKind) to High(TCallKind) do
    Result := Result + FTotals[Kind].Cost;
end;

function TBill.Seconds: Integer;
var
  Kind: TCallKind;
begin
  Result := 0;
  for Kind := Low(TCallKind) to High(TCallKind) do
    Inc(Result, FTotals[Kind].Seconds);
end;

end.
