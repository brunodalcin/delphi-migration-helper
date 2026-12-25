unit HtAudit;

interface

uses Classes, HtRates, HtStays;

{ Closes one day: puts the night on the bill of each guest and returns the income. }
function PostNight(Stays: TStayBook; Rates: TRateTable; Night: TDateTime): Currency;
procedure IncomeReport(Stays: TStayBook; First, Last: TDateTime; Lines: TStrings);

implementation

uses SysUtils, HtTypes, HtText, HtLocale;

function AlreadyPosted(Stay: TStay; Night: TDateTime): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to Stay.Folio.Count - 1 do
    if (Stay.Folio[I].Kind = ckRoom) and (Trunc(Stay.Folio[I].Day) = Trunc(Night)) then
      Result := True;
end;

function PostNight(Stays: TStayBook; Rates: TRateTable; Night: TDateTime): Currency;
var
  I, Percent: Integer;
  Stay: TStay;
  Price: Currency;
begin
  Result := 0;
  for I := 0 to Stays.Count - 1 do
  begin
    Stay := Stays[I];
    if (Stay.State <> ssInHouse) or not Stay.Overlaps(Trunc(Night), Trunc(Night) + 1) or
      AlreadyPosted(Stay, Night) then
      Continue;
    Price := Rates.NightRate(Stay.Room.Category, Trunc(Night));
    Stay.Folio.Add(Trunc(Night), ckRoom, 'Night in room ' + IntToStr(Stay.Room.Number), Price);
    Result := Result + Price;
    Percent := Rates.LongStayPercent(Stay.Nights);
    if Percent > 0 then
    begin
      Price := PercentOf(Price, Percent);
      Stay.Folio.Add(Trunc(Night), ckDiscount, Format('Long stay %d%%', [Percent]), Price);
      Result := Result - Price;
    end;
  end;
end;

procedure IncomeReport(Stays: TStayBook; First, Last: TDateTime; Lines: TStrings);
var
  Totals: array[TChargeKind] of Currency;
  Kind: TChargeKind;
  I, J: Integer;
  Sum: Currency;
begin
  for Kind := Low(Kind) to High(Kind) do
    Totals[Kind] := 0;
  for I := 0 to Stays.Count - 1 do
    for J := 0 to Stays[I].Folio.Count - 1 do
      with Stays[I].Folio[J] do
        if (Day >= First) and (Day < Last + 1) then
          Totals[Kind] := Totals[Kind] + Amount;
  Lines.Add('Income from ' + DayText(First) + ' to ' + DayText(Last));
  Sum := 0;
  for Kind := Low(Kind) to ckDiscount do
  begin
    Lines.Add(PadRight(ChargeNames[Kind], 16) + PadLeft(AmountText(Totals[Kind]), 14));
    Sum := Sum + Totals[Kind];
  end;
  Lines.Add(PadRight('Total', 10) + PadLeft(MoneyText(Sum), 20));
end;

end.
