unit CallDesk;

interface

procedure OpenPeriod(Year, Month: Word);
procedure ClosePeriod;
procedure AddExtension(const Extension, Owner: string);
procedure LoadRates(const FileName: string);
procedure LoadCalls(const FileName: string);
procedure CloseBills;
function CallCount: Integer;
function RejectedLines: Integer;
function RepeatedCalls: Integer;
function ExtensionCost(const Extension: string): Currency;
function CallsAfterHours: Integer;
function PrintBill(const Extension: string): string;
function PrintSummary: string;
function PrintHours: string;
procedure SaveArchive(const FileName: string);

{ Lines month;owner;calls;seconds;cost of an extension }
function ArchiveText(const FileName, Extension: string): string;

implementation

uses SysUtils, Classes, CallTypes, CallText, CallList, CallReader, CallRates, CallBill,
  CallPrint, CallArchive;

type
  TAfterHours = class
    Count: Integer;
    Cost: Currency;
  end;

var
  Period: Integer;
  Calls: TCallList;
  Rates: TRateTable;
  Bills: TList;
  Rejected, Repeated: Integer;

procedure ClosePeriod;
var
  I: Integer;
begin
  if Bills <> nil then
    for I := 0 to Bills.Count - 1 do
      TBill(Bills[I]).Free;
  FreeAndNil(Bills);
  FreeAndNil(Rates);
  FreeAndNil(Calls);
end;

procedure OpenPeriod(Year, Month: Word);
begin
  ClosePeriod;
  Period := Year * 100 + Month;
  Calls := TCallList.Create;
  Rates := TRateTable.Create;
  Bills := TList.Create;
  Rejected := 0;
  Repeated := 0;
end;

function FindBill(const Extension: string): TBill;
var
  I: Integer;
begin
  for I := 0 to Bills.Count - 1 do
  begin
    Result := TBill(Bills[I]);
    if Result.Extension = Extension then
      Exit;
  end;
  Result := nil;
end;

function NeedBill(const Extension: string): TBill;
begin
  Result := FindBill(Extension);
  if Result = nil then
    raise ECallError.CreateFmt('Extension %s not found', [Extension]);
end;

procedure AddExtension(const Extension, Owner: string);
begin
  if FindBill(Extension) <> nil then
    raise ECallError.CreateFmt('Extension %s used twice', [Extension]);
  Bills.Add(TBill.Create(Extension, Owner));
end;

procedure LoadRates(const FileName: string);
begin
  Rates.LoadFromFile(FileName);
end;

procedure LoadCalls(const FileName: string);
var
  Reader: TExchangeReader;
begin
  Reader := TExchangeReader.Create(Calls);
  try
    Reader.ReadFile(FileName);
    Inc(Rejected, Reader.BadLines);
  finally
    Reader.Free;
  end;
  Calls.Sort;
  Inc(Repeated, Calls.RemoveRepeated);
end;

procedure RateCall(Call: TCall; Data: Longint);
begin
  TRateTable(Data).Rate(Call);
end;

procedure CloseBills;
var
  I: Integer;
begin
  Calls.ForEach(RateCall, Longint(Rates));
  for I := 0 to Calls.Count - 1 do
    if FindBill(Calls[I].Extension) = nil then
      AddExtension(Calls[I].Extension, 'Not registered');
  for I := 0 to Bills.Count - 1 do
    TBill(Bills[I]).Collect(Calls);
end;

function CallCount: Integer;
begin
  Result := Calls.Count;
end;

function RejectedLines: Integer;
begin
  Result := Rejected;
end;

function RepeatedCalls: Integer;
begin
  Result := Repeated;
end;

function ExtensionCost(const Extension: string): Currency;
begin
  Result := NeedBill(Extension).Cost;
end;

procedure CountAfterHours(Call: TCall; Data: Longint);
begin
  if IsReduced(Call.Started) then
  begin
    Inc(TAfterHours(Data).Count);
    TAfterHours(Data).Cost := TAfterHours(Data).Cost + Call.Cost;
  end;
end;

function CallsAfterHours: Integer;
var
  Counter: TAfterHours;
begin
  Counter := TAfterHours.Create;
  try
    Calls.ForEach(CountAfterHours, Longint(Counter));
    Result := Counter.Count;
  finally
    Counter.Free;
  end;
end;

function PrintBill(const Extension: string): string;
begin
  Result := BillText(NeedBill(Extension));
end;

function PrintSummary: string;
var
  I: Integer;
  Bill: TBill;
  Total: Currency;
begin
  Result := '';
  Total := 0;
  for I := 0 to Bills.Count - 1 do
  begin
    Bill := TBill(Bills[I]);
    Result := Result + Cell(Bill.Extension, 8) + Cell(Bill.Owner, 26) +
      Cell(Bill.Calls.Count, 7) + Cell(Bill.Cost, 11) + #13#10;
    Total := Total + Bill.Cost;
  end;
  Result := Result + Cell('Total', 8) + Cell(Bills.Count, 4) + Cell(' extensions', 22) +
    Cell(Calls.Count, 7) + Cell(Total, 11) + #13#10;
end;

function PrintHours: string;
begin
  Result := HourText(Calls);
end;

procedure SaveArchive(const FileName: string);
var
  I: Integer;
begin
  for I := 0 to Bills.Count - 1 do
    ArchiveBill(FileName, TBill(Bills[I]), Period);
end;

function ArchiveText(const FileName, Extension: string): string;
var
  Items: TArchivedBills;
  I: Integer;
begin
  Items := ReadArchive(FileName, Extension);
  Result := '';
  for I := 0 to High(Items) do
    Result := Result + Format('%d;%s;%d;%d;%s', [Items[I].Month, Items[I].Owner, Items[I].Calls,
      Items[I].Seconds, AmountText(Items[I].Cost)]) + #13#10;
end;

initialization

finalization
  ClosePeriod;

end.
