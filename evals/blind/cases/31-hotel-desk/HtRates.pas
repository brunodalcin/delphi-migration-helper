unit HtRates;

interface

uses Classes;

type
  TRateTable = class
  private
    FSeasons: TList;
    procedure Clear;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function NightRate(const Category: string; Night: TDateTime): Currency;
    function StayPrice(const Category: string; Arrival, Departure: TDateTime): Currency;
    function LongStayPercent(Nights: Integer): Integer;
  end;

implementation

uses SysUtils, HtTypes, HtText, HtLocale;

type
  TSeason = class
    Category: string;
    First, Last: TDateTime;
    WeekPrice: Currency;
    WeekendPrice: Currency;
  end;

constructor TRateTable.Create;
begin
  inherited Create;
  FSeasons := TList.Create;
end;

destructor TRateTable.Destroy;
begin
  Clear;
  FSeasons.Free;
  inherited Destroy;
end;

procedure TRateTable.Clear;
var
  I: Integer;
begin
  for I := 0 to FSeasons.Count - 1 do
    TSeason(FSeasons[I]).Free;
  FSeasons.Clear;
end;

{ category;first day;last day;price;price on Friday and Saturday }
procedure TRateTable.LoadFromFile(const FileName: string);
var
  Lines: TStringList;
  Line, Weekend: string;
  Season: TSeason;
  I: Integer;
begin
  Clear;
  Lines := TStringList.Create;
  try
    LoadTable(FileName, Lines);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      Season := TSeason.Create;
      FSeasons.Add(Season);
      Season.Category := UpperCase(NextField(Line, ';'));
      Season.First := ParseDay(NextField(Line, ';'));
      Season.Last := ParseDay(NextField(Line, ';'));
      if Season.Last < Season.First then
        raise EHotelError.CreateFmt('Season %d ends before it begins', [I + 1]);
      Season.WeekPrice := ParseAmount(NextField(Line, ';'));
      Weekend := NextField(Line, ';');
      if Weekend = '' then
        Season.WeekendPrice := Season.WeekPrice
      else
        Season.WeekendPrice := ParseAmount(Weekend);
    end;
  finally
    Lines.Free;
  end;
end;

{ The last line that fits wins, so that special days go to the end of the file. }
function TRateTable.NightRate(const Category: string; Night: TDateTime): Currency;
var
  I: Integer;
  Season: TSeason;
begin
  for I := FSeasons.Count - 1 downto 0 do
  begin
    Season := TSeason(FSeasons[I]);
    if (Season.Category = Category) and (Night >= Season.First) and (Night <= Season.Last) then
    begin
      if DayOfWeek(Night) in [6, 7] then
        Result := Season.WeekendPrice
      else
        Result := Season.WeekPrice;
      Exit;
    end;
  end;
  raise EHotelError.CreateFmt('No price for %s on %s', [Category, DayText(Night)]);
end;

function TRateTable.LongStayPercent(Nights: Integer): Integer;
begin
  if Nights >= 14 then
    Result := 12
  else if Nights >= 7 then
    Result := 5
  else
    Result := 0;
end;

function TRateTable.StayPrice(const Category: string; Arrival, Departure: TDateTime): Currency;
var
  Day, Nights: Integer;
begin
  Result := 0;
  Nights := Trunc(Departure) - Trunc(Arrival);
  for Day := 0 to Nights - 1 do
    Result := Result + NightRate(Category, Trunc(Arrival) + Day);
  Result := Result - PercentOf(Result, LongStayPercent(Nights));
end;

end.
