unit BxSettle;

interface

uses Classes, BxShows, BxOrders;

{ What the theatre owes to the promoter of a show, as a CSV file: texts in quotation marks,
  numbers without them }
procedure PrintSettlement(Lines: TStrings; Show: TShow; Orders: TOrderList);

implementation

uses SysUtils, Variants, BxTypes, BxText;

const
  FeePercent = 12;

function FieldText(const Value: Variant): string;
var
  Amount: Currency;
begin
  case VarType(Value) of
    varString, varUString, varOleStr:
      Result := '"' + StringReplace(Value, '"', '""', [rfReplaceAll]) + '"';
    varCurrency:
      begin
        Amount := Value;
        Result := CentsText(Round(Amount * 100));
      end;
    varBoolean:
      if Value then
        Result := 'yes'
      else
        Result := 'no';
  else
    Result := VarToStr(Value);
  end;
end;

function Row(const Values: array of Variant): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(Values) do
  begin
    if I > 0 then
      Result := Result + ',';
    Result := Result + FieldText(Values[I]);
  end;
end;

procedure PrintSettlement(Lines: TStrings; Show: TShow; Orders: TOrderList);
var
  Counts: array[TPriceKind] of Integer;
  Sums: array[TPriceKind] of Currency;
  Kind: TPriceKind;
  I, J, Tickets: Integer;
  Total, Fee: Currency;
  Title: string;
begin
  for Kind := Low(TPriceKind) to High(TPriceKind) do
  begin
    Counts[Kind] := 0;
    Sums[Kind] := 0;
  end;
  for I := 0 to Orders.Count - 1 do
    if (Orders[I].ShowId = Show.Id) and (Orders[I].State = osPaid) then
      for J := 0 to High(Orders[I].Seats) do
      begin
        Kind := Orders[I].Seats[J].Kind;
        Inc(Counts[Kind]);
        Sums[Kind] := Sums[Kind] + Orders[I].Seats[J].Cents / 100;
      end;
  Title := Show.Title;
  Lines.Add(Row([Show.Promoter, Title, DateText(Show.Day)]));
  Total := 0;
  Tickets := 0;
  for Kind := Low(TPriceKind) to High(TPriceKind) do
  begin
    Title := KindTitles[Kind];
    Lines.Add(Row([Title, Counts[Kind], Sums[Kind]]));
    Total := Total + Sums[Kind];
    Inc(Tickets, Counts[Kind]);
  end;
  Fee := Round(Total * FeePercent) / 100;
  Title := 'Total';
  Lines.Add(Row([Title, Tickets, Total]));
  Title := 'Fee of the house';
  Lines.Add(Row([Title, FeePercent, Fee]));
  Title := 'To the promoter';
  Lines.Add(Row([Title, Show.Map.FreeCount = 0, Total - Fee]));
end;

end.
