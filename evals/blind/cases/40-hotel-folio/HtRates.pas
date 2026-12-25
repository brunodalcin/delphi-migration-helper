unit HtRates;

interface

uses Classes;

type
  TSeason = class
  public
    FirstDay: Integer;
    LastDay: Integer;
    Percent: Integer;
  end;

  TRateTable = class
  private
    FCategories: TStringList;
    FSeasons: TList;
    function GetSeason(Index: Integer): TSeason;
  public
    WeekendPercent: Integer;
    constructor Create;
    destructor Destroy; override;
    procedure SetRate(const Category: string; Amount: Currency);
    procedure AddSeason(FirstDay, LastDay, Percent: Integer);
    function SeasonPercent(Day: Integer): Integer;
    function RateOf(const Category: string; Day, Guests: Integer): Currency;
  end;

implementation

uses SysUtils, HtTypes;

const
  ThirdGuestPercent = 25;

constructor TRateTable.Create;
begin
  inherited Create;
  FCategories := TStringList.Create;
  FCategories.Sorted := True;
  FSeasons := TList.Create;
end;

destructor TRateTable.Destroy;
var
  I: Integer;
begin
  for I := 0 to FSeasons.Count - 1 do
    GetSeason(I).Free;
  FSeasons.Free;
  FCategories.Free;
  inherited Destroy;
end;

function TRateTable.GetSeason(Index: Integer): TSeason;
begin
  Result := TSeason(FSeasons[Index]);
end;

{ The price in cents goes in the place of the object }
procedure TRateTable.SetRate(const Category: string; Amount: Currency);
var
  Index: Integer;
begin
  Index := FCategories.IndexOf(Category);
  if Index < 0 then
    Index := FCategories.Add(Category);
  FCategories.Objects[Index] := TObject(Integer(MoneyCents(Amount)));
end;

procedure TRateTable.AddSeason(FirstDay, LastDay, Percent: Integer);
var
  Season: TSeason;
begin
  if LastDay < FirstDay then
    raise EHotelError.Create('The season ends before it starts');
  Season := TSeason.Create;
  Season.FirstDay := FirstDay;
  Season.LastDay := LastDay;
  Season.Percent := Percent;
  FSeasons.Add(Season);
end;

{ With seasons that overlap, the last one that was added counts }
function TRateTable.SeasonPercent(Day: Integer): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := FSeasons.Count - 1 downto 0 do
    if (Day >= GetSeason(I).FirstDay) and (Day <= GetSeason(I).LastDay) then
    begin
      Result := GetSeason(I).Percent;
      Exit;
    end;
end;

function TRateTable.RateOf(const Category: string; Day, Guests: Integer): Currency;
var
  Index, Percent, Extra: Integer;
  Cents: Int64;
begin
  Index := FCategories.IndexOf(Category);
  if Index < 0 then
    raise EHotelError.CreateFmt('No rate for %s', [Category]);
  Cents := Integer(FCategories.Objects[Index]);
  Percent := 100 + SeasonPercent(Day);
  if DayOfWeek(Day) in [6, 7] then
    Inc(Percent, WeekendPercent);
  Extra := Guests - 2;
  if Extra < 0 then
    Extra := 0;
  Cents := (Cents * Percent + 50) div 100;
  Cents := Cents + (Cents * Extra * ThirdGuestPercent + 50) div 100;
  Result := CentsToMoney(Cents);
end;

end.
