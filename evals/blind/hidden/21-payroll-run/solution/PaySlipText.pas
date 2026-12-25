unit PaySlipText;

interface

uses PayCalc;

const
  SlipWidth = 64;

{ Text for the matrix printer: every line has exactly SlipWidth columns. }
function BuildSlip(const Company, Title: string; Slip: TPaySlip; PayDay: TDateTime): string;

implementation

uses SysUtils, PayTypes, PayEvents, PayMoney;

type
  TSlipLine = class
  private
    FText: string;
  public
    constructor Create;
    procedure PutAt(Column: Integer; const Text: string);
    procedure PutRight(LastColumn: Integer; const Text: string);
    procedure Rule(Mark: Char);
    function Take: string;
  end;

const
  RefColumn = 34;
  EarningColumn = 52;
  DeductionColumn = 64;

constructor TSlipLine.Create;
begin
  inherited Create;
  FText := StringOfChar(' ', SlipWidth);
end;

procedure TSlipLine.PutAt(Column: Integer; const Text: string);
var
  Count: Integer;
begin
  Count := Length(Text);
  if Column + Count - 1 > SlipWidth then
    Count := SlipWidth - Column + 1;
  if (Column < 1) or (Count <= 0) then
    Exit;
  UniqueString(FText);
  Move(Text[1], FText[Column], Count * SizeOf(Char));
end;

procedure TSlipLine.PutRight(LastColumn: Integer; const Text: string);
begin
  PutAt(LastColumn - Length(Text) + 1, Text);
end;

procedure TSlipLine.Rule(Mark: Char);
begin
  FText := StringOfChar(Mark, SlipWidth);
end;

function TSlipLine.Take: string;
begin
  Result := FText + #13#10;
  FText := StringOfChar(' ', SlipWidth);
end;

function BuildSlip(const Company, Title: string; Slip: TPaySlip; PayDay: TDateTime): string;
var
  Line: TSlipLine;
  I: Integer;
  Event: TPayEvent;
begin
  Line := TSlipLine.Create;
  try
    Line.PutAt(1, Company);
    Line.PutRight(SlipWidth, Title);
    Result := Line.Take;
    Line.PutAt(1, PadZero(Slip.Employee.Code, 6) + ' ' + Slip.Employee.Name);
    Result := Result + Line.Take;
    Line.Rule('=');
    Result := Result + Line.Take;
    for I := 0 to Slip.Events.Count - 1 do
    begin
      Event := Slip.Events[I];
      Line.PutAt(1, IntToStr(Event.Code));
      Line.PutAt(5, Event.Title);
      Line.PutRight(RefColumn + 5, Event.Reference);
      if Event.Side = esEarning then
        Line.PutRight(EarningColumn, MoneyText(Event.Amount))
      else
        Line.PutRight(DeductionColumn, MoneyText(Event.Amount));
      Result := Result + Line.Take;
    end;
    Line.Rule('-');
    Result := Result + Line.Take;
    Line.PutAt(1, 'Totals');
    Line.PutRight(EarningColumn, MoneyText(Slip.Events.Total(esEarning)));
    Line.PutRight(DeductionColumn, MoneyText(Slip.Events.Total(esDeduction)));
    Result := Result + Line.Take;
    Line.PutAt(1, 'To receive on ' + FormatDateTime('dd"."mm"."yyyy', PayDay));
    Line.PutRight(DeductionColumn, MoneyText(Slip.Events.Net));
    Result := Result + Line.Take;
  finally
    Line.Free;
  end;
end;

end.
