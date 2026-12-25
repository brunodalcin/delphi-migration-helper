unit PkDayClose;

interface

uses Classes, PkTypes, PkJournal;

type
  TDayTotals = record
    Count: array[TEntryKind] of Integer;
    Income: TCents;
    LongestQueue: Integer;
    BusiestHour: Integer;
  end;

{ Totals of one day, from the journal }
function TotalsOf(Journal: TJournal; const Day: string): TDayTotals;
procedure PrintTotals(Lines: TStrings; const Day: string; const Totals: TDayTotals);

implementation

uses SysUtils;

function TotalsOf(Journal: TJournal; const Day: string): TDayTotals;
var
  Lines: TStringList;
  Entry: TJournalEntry;
  Hours: array[0..23] of Integer;
  I, Hour: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  FillChar(Hours, SizeOf(Hours), 0);
  Lines := TStringList.Create;
  try
    Journal.Read(Lines);
    for I := 0 to Lines.Count - 1 do
    begin
      if Copy(Lines[I], 1, 8) <> Day then
        Continue;
      Entry := ParseEntry(Lines[I]);
      Inc(Result.Count[Entry.Kind]);
      Inc(Result.Income, Entry.Amount);
      if Entry.Kind = ekIn then
        Inc(Hours[StrToInt(Copy(Entry.Stamp, 9, 2))]);
    end;
  finally
    Lines.Free;
  end;
  for Hour := 0 to 23 do
    if Hours[Hour] > Result.LongestQueue then
    begin
      Result.LongestQueue := Hours[Hour];
      Result.BusiestHour := Hour;
    end;
end;

procedure PrintTotals(Lines: TStrings; const Day: string; const Totals: TDayTotals);
begin
  Lines.Add('Garage, day ' + Copy(Day, 7, 2) + '.' + Copy(Day, 5, 2) + '.' + Copy(Day, 1, 4));
  Lines.Add(Format('Cars in      %6d', [Totals.Count[ekIn] + Totals.Count[ekPermit]]));
  Lines.Add(Format('Cars out     %6d', [Totals.Count[ekOut]]));
  Lines.Add(Format('Lost tickets %6d', [Totals.Count[ekLost]]));
  Lines.Add(Format('Income       %9s', [CentsText(Totals.Income)]));
  if Totals.LongestQueue > 0 then
    Lines.Add(Format('Busiest hour %.2d:00 with %d cars', [Totals.BusiestHour,
      Totals.LongestQueue]));
end;

end.
