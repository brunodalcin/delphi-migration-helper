unit PkTariff;

interface

uses Classes, PkTypes;

type
  TTariff = class
  private
    FSteps: TList;
    FGrace: Integer;
    FDayMaximum: TCents;
    FNightPrice: TCents;
    FNightFrom, FNightTo: Integer;
    FWeekendPercent: Integer;
    FLostPrice: TCents;
    procedure Clear;
    function StepPrice(Minutes: Integer): TCents;
    function IsNight(Arrival, Departure: Integer): Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function PriceOf(Arrival, Departure: Integer): TCents;
    property LostPrice: TCents read FLostPrice;
    property Grace: Integer read FGrace;
  end;

implementation

uses SysUtils, PkClock;

type
  TStep = class
    UpTo: Integer;       { minutes; 0 for every hour that comes after }
    Price: TCents;
  end;

constructor TTariff.Create;
begin
  inherited Create;
  FSteps := TList.Create;
end;

destructor TTariff.Destroy;
begin
  Clear;
  FSteps.Free;
  inherited Destroy;
end;

procedure TTariff.Clear;
var
  I: Integer;
begin
  for I := 0 to FSteps.Count - 1 do
    TStep(FSteps[I]).Free;
  FSteps.Clear;
end;

{ STEP;minutes;cents and single values such as GRACE;10 }
procedure TTariff.LoadFromFile(const FileName: string);
var
  Lines: TStringList;
  Line, Name: string;
  Step: TStep;
  I: Integer;
begin
  Clear;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      Name := UpperCase(CutField(Line));
      if Name = '' then
        Continue
      else if Name = 'STEP' then
      begin
        Step := TStep.Create;
        FSteps.Add(Step);
        Step.UpTo := StrToInt(CutField(Line));
        Step.Price := StrToInt(CutField(Line));
      end
      else if Name = 'GRACE' then
        FGrace := StrToInt(CutField(Line))
      else if Name = 'DAY' then
        FDayMaximum := StrToInt(CutField(Line))
      else if Name = 'LOST' then
        FLostPrice := StrToInt(CutField(Line))
      else if Name = 'WEEKEND' then
        FWeekendPercent := StrToInt(CutField(Line))
      else if Name = 'NIGHT' then
      begin
        FNightFrom := StrToInt(CutField(Line)) * 60;
        FNightTo := StrToInt(CutField(Line)) * 60;
        FNightPrice := StrToInt(CutField(Line));
      end
      else
        raise EGarageError.CreateFmt('Unknown line in the tariff: %s', [Name]);
    end;
  finally
    Lines.Free;
  end;
  if FSteps.Count = 0 then
    raise EGarageError.Create('The tariff has no steps');
end;

function TTariff.StepPrice(Minutes: Integer): TCents;
var
  I, Last: Integer;
  Step: TStep;
begin
  Result := 0;
  Last := 0;
  for I := 0 to FSteps.Count - 1 do
  begin
    Step := TStep(FSteps[I]);
    if Step.UpTo = 0 then
    begin
      Inc(Result, Step.Price * ((Minutes - Last + 59) div 60));
      Break;
    end;
    Result := Step.Price;
    Last := Step.UpTo;
    if Minutes <= Step.UpTo then
      Break;
  end;
  if (FDayMaximum > 0) and (Result > FDayMaximum) then
    Result := FDayMaximum;
end;

{ The price of the night is for cars that arrive in the evening and leave in the morning. }
function TTariff.IsNight(Arrival, Departure: Integer): Boolean;
begin
  Result := (FNightPrice > 0) and (MinuteOfDay(Arrival) >= FNightFrom) and
    (DayNumber(Departure) = DayNumber(Arrival) + 1) and (MinuteOfDay(Departure) <= FNightTo);
end;

function TTariff.PriceOf(Arrival, Departure: Integer): TCents;
var
  Minutes: Integer;
begin
  Minutes := Departure - Arrival;
  if Minutes < 0 then
    raise EGarageError.Create('The car left before it came');
  if Minutes <= FGrace then
  begin
    Result := 0;
    Exit;
  end;
  Result := FDayMaximum * (Minutes div DayMinutes);
  if Minutes mod DayMinutes > 0 then
    Inc(Result, StepPrice(Minutes mod DayMinutes));
  if IsNight(Arrival, Departure) and (Result > FNightPrice) then
    Result := FNightPrice;
  if IsWeekend(Arrival) then
    Dec(Result, Result * FWeekendPercent div 100);
end;

end.
