unit PaySlips;

interface

procedure SetCompany(const Name: string);
procedure StartSlip(Registration: Integer; const Employee, Job: string; Month: TDateTime);
procedure AddItem(Code: Integer; const Text: string; Value: Currency);
function SlipCount: Integer;
function NetText: string;
function SlipMonthText: string;
procedure SaveSpool(const FileName: string; PaidOn: TDateTime);
procedure ClearSlips;

implementation

uses Classes, PayTypes, PayText, MatrixPrinter, SlipLayout;

var
  Company: string;
  Slips: TList;

procedure SetCompany(const Name: string);
begin
  Company := Name;
end;

procedure StartSlip(Registration: Integer; const Employee, Job: string; Month: TDateTime);
begin
  Slips.Add(TPaySlip.Create(Registration, Employee, Job, Month));
end;

function LastSlip: TPaySlip;
begin
  if Slips.Count = 0 then
    raise EPayError.Create('No pay slip');
  Result := TPaySlip(Slips.Last);
end;

procedure AddItem(Code: Integer; const Text: string; Value: Currency);
begin
  LastSlip.Add(Code, Text, Value);
end;

function SlipCount: Integer;
begin
  Result := Slips.Count;
end;

function NetText: string;
begin
  Result := 'R$ ' + MoneyText(LastSlip.Earnings - LastSlip.Deductions);
end;

function SlipMonthText: string;
begin
  Result := MonthText(LastSlip.Month);
end;

procedure SaveSpool(const FileName: string; PaidOn: TDateTime);
var
  Spool: TFileStream;
  Printer: TMatrixPrinter;
  I: Integer;
begin
  Spool := TFileStream.Create(FileName, fmCreate);
  try
    Printer := TMatrixPrinter.Create(Spool);
    try
      for I := 0 to Slips.Count - 1 do
        PrintSlip(Printer, TPaySlip(Slips[I]), Company, PaidOn);
    finally
      Printer.Free;
    end;
  finally
    Spool.Free;
  end;
end;

procedure ClearSlips;
var
  I: Integer;
begin
  for I := 0 to Slips.Count - 1 do
    TPaySlip(Slips[I]).Free;
  Slips.Clear;
end;

initialization
  Slips := TList.Create;

finalization
  ClearSlips;
  Slips.Free;

end.
