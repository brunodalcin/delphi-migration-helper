unit SlipLayout;

interface

uses PayTypes, MatrixPrinter;

procedure PrintSlip(Printer: TMatrixPrinter; Slip: TPaySlip; const Company: string;
  PaidOn: TDateTime);

implementation

uses SysUtils, PayText;

const
  SlipWidth = 60;
  TextWidth = 30;
  ValueWidth = 12;

procedure PrintItem(Printer: TMatrixPrinter; Item: TPayItem);
var
  Line: string;
begin
  Line := Format('%.4d ', [Item.Code]) + PadRight(Item.Text, TextWidth);
  if Item.Value > 0 then
    Line := Line + PadLeft(MoneyText(Item.Value), ValueWidth)
  else
    Line := Line + StringOfChar(' ', ValueWidth) + PadLeft(MoneyText(-Item.Value), ValueWidth);
  Printer.Line(Line, psNormal);
end;

procedure PrintSlip(Printer: TMatrixPrinter; Slip: TPaySlip; const Company: string;
  PaidOn: TDateTime);
var
  I: Integer;
begin
  Printer.Line(Center(Company, SlipWidth), psBold);
  Printer.Line(PadRight('RECIBO DE PAGAMENTO', TextWidth) + MonthText(Slip.Month), psNormal);
  Printer.Line(Format('%.6d %s', [Slip.Registration, Slip.Employee]), psBold);
  Printer.Line(Slip.Job, psCondensed);
  Printer.Line(StringOfChar('-', SlipWidth), psNormal);
  for I := 0 to Slip.Count - 1 do
    PrintItem(Printer, Slip[I]);
  Printer.Line(StringOfChar('-', SlipWidth), psNormal);
  Printer.Line(PadRight('TOTAIS', TextWidth + 5) + PadLeft(MoneyText(Slip.Earnings), ValueWidth) +
    PadLeft(MoneyText(Slip.Deductions), ValueWidth), psNormal);
  Printer.Line('A RECEBER ' + MoneyText(Slip.Earnings - Slip.Deductions), psBold);
  Printer.Skip(1);
  Printer.Line('Pago em ' + DateText(PaidOn), psCondensed);
  Printer.EndPage;
end;

end.
