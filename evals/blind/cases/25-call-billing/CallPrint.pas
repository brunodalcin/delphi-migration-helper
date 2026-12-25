unit CallPrint;

interface

uses CallBill, CallList;

const
  BillWidth = 72;

function BillText(Bill: TBill): string;

{ How many calls and how much in each hour of the day, only hours with calls }
function HourText(Calls: TCallList): string;

implementation

uses SysUtils, Classes, CallTypes, CallText;

function CallLine(Call: TCall): string;
begin
  Result := StampText(Call.Started) + ' ' + DurationText(Call.Seconds) + ' ' +
    Cell(Call.Number, 15) + Cell(Call.Destination, 14) + Cell(Call.Units, 8) + Cell(Call.Cost, 11);
end;

function BillText(Bill: TBill): string;
var
  Lines: TStringList;
  Kind: TCallKind;
  I: Integer;
begin
  Lines := TStringList.Create;
  try
    Lines.Add('Extension ' + Cell(Bill.Extension, 8) + Bill.Owner);
    Lines.Add(RuleLine(BillWidth));
    for I := 0 to Bill.Calls.Count - 1 do
      Lines.Add(CallLine(TCall(Bill.Calls[I])));
    Lines.Add(RuleLine(BillWidth));
    for Kind := Low(TCallKind) to High(TCallKind) do
      if Bill.Totals[Kind].Calls > 0 then
        Lines.Add(Cell(KindNames[Kind], 15) + DurationText(Bill.Totals[Kind].Seconds) +
          Cell(Bill.Totals[Kind].Calls, 38) + Cell(Bill.Totals[Kind].Cost, 11));
    Lines.Add(Cell('Total', 15) + DurationText(Bill.Seconds) + Cell(Bill.Calls.Count, 38) +
      Cell(Bill.Cost, 11));
    if Bill.Longest <> nil then
      Lines.Add('Longest call: ' + Bill.Longest.Number + ', ' +
        DurationText(Bill.Longest.Seconds));
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

function HourText(Calls: TCallList): string;
var
  Hours: array[0..23] of record
    Calls: Integer;
    Cost: Currency;
  end;
  I: Integer;
  Hour, Minute, Second, Milli: Word;
begin
  FillChar(Hours, SizeOf(Hours), 0);
  for I := 0 to Calls.Count - 1 do
  begin
    DecodeTime(Calls[I].Started, Hour, Minute, Second, Milli);
    Inc(Hours[Hour].Calls);
    Hours[Hour].Cost := Hours[Hour].Cost + Calls[I].Cost;
  end;
  Result := '';
  for I := 0 to 23 do
    if Hours[I].Calls > 0 then
      Result := Result + Cell(I, 2) + 'h' + Cell(Hours[I].Calls, 6) + Cell(Hours[I].Cost, 11) +
        #13#10;
end;

end.
