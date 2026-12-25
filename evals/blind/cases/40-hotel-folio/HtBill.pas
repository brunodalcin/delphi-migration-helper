unit HtBill;

interface

uses Classes, HtFolio;

procedure PrintBill(Stream: TStream; const Hotel: string; Folio: TFolio);
procedure PrintHouse(Stream: TStream; const Hotel: string; Folios: TList; Day: Integer);

implementation

uses SysUtils, HtTypes, HtText, HtPrinter;

const
  BillWidth = 60;

procedure Rule(var F: TextFile; Mark: Char);
begin
  Writeln(F, StringOfChar(Mark, BillWidth));
end;

procedure PrintBill(Stream: TStream; const Hotel: string; Folio: TFolio);
var
  F: TextFile;
  I: Integer;
  Kind: TChargeKind;
  Running: Currency;
begin
  AssignStream(F, Stream);
  Rewrite(F);
  Writeln(F, FitLeft(Hotel, 44), FitRight('Room ' + IntToStr(Folio.Room), 16));
  Writeln(F, FitLeft(Folio.Guest, 44), FitRight(Folio.Locator, 16));
  if Folio.Company <> '' then
    Writeln(F, Folio.Company);
  Writeln(F, 'From ', DayText(Folio.Arrival), ' to ', DayText(Folio.Departure), ', ',
    Folio.Guests, ' guest(s)');
  Rule(F, '=');
  Running := 0;
  for I := 0 to Folio.Count - 1 do
  begin
    Running := Running + Folio[I].Amount;
    Writeln(F, Copy(DayText(Folio[I].Day), 1, 5), ' ', FitLeft(Folio[I].Text, 30),
      FitRight(MoneyText(Folio[I].Amount), 12), FitRight(MoneyText(Running), 12));
  end;
  Rule(F, '-');
  for Kind := Low(TChargeKind) to High(TChargeKind) do
    if Folio.TotalOf(Kind) <> 0 then
      Writeln(F, FitRight(ChargeNames[Kind], 36), FitRight(MoneyText(Folio.TotalOf(Kind)), 12));
  Writeln(F, FitRight('To pay', 36), FitRight(MoneyText(Folio.Balance), 12));
  CloseFile(F);
end;

{ One line for each room that is taken, for the reception }
procedure PrintHouse(Stream: TStream; const Hotel: string; Folios: TList; Day: Integer);
var
  F: TextFile;
  I: Integer;
  Folio: TFolio;
  Total: Currency;
begin
  AssignStream(F, Stream);
  Rewrite(F);
  Writeln(F, Hotel, ', ', DayText(Day));
  Total := 0;
  for I := 0 to Folios.Count - 1 do
  begin
    Folio := TFolio(Folios[I]);
    Total := Total + Folio.Balance;
    Write(F, Folio.Room:5, ' ', FitLeft(Folio.Guest, 24), Folio.Guests:3);
    if Folio.Departure <= Day then
      Write(F, ' leaves')
    else
      Write(F, Folio.Departure - Day:4, ' n.');
    Writeln(F, FitRight(MoneyText(Folio.Balance), 12));
  end;
  Writeln(F, 'Total ', MoneyText(Total));
  CloseFile(F);
end;

end.
