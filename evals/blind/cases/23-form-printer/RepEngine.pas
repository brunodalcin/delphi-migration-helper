unit RepEngine;

interface

uses Classes, RepTypes, RepData, RepTemplate, RepPage, RepExpr, RepValues, RepPrinter;

type
  TReportEngine = class(TInterfacedObject, IValueSource)
  private
    FData: TReportData;
    FTemplate: TTemplate;
    FOutput: TPageOutput;
    FPage: TReportPage;
    FVariables: TVariables;
    FEvaluator: TEvaluator;
    FScope: TList;
    FCurrent: TRow;
    FRow: Integer;
    FPageNumber: Integer;
    procedure CheckRoom(Lines: Integer);
    procedure StartPage;
    procedure FinishPage;
    procedure PrintBand(Band: TBandKind);
    procedure PrintLines(Band: TBandKind);
    function GroupValue(Row: TRow): string;
    procedure PrintGroup(Rows: TList);
  protected
    function ValueOf(const Name: string; var Value: Variant): Boolean;
    function SumOf(const Name: string): Double;
  public
    constructor Create(AData: TReportData; ATemplate: TTemplate; AVariables: TVariables);
    destructor Destroy; override;
    procedure Run(AOutput: TPageOutput);
    property PageNumber: Integer read FPageNumber;
  end;

implementation

uses SysUtils, RepFormat;

constructor TReportEngine.Create(AData: TReportData; ATemplate: TTemplate;
  AVariables: TVariables);
begin
  inherited Create;
  FData := AData;
  FTemplate := ATemplate;
  FVariables := AVariables;
  FPage := TReportPage.Create(ATemplate.PageRows, ATemplate.PageColumns);
end;

destructor TReportEngine.Destroy;
begin
  FPage.Free;
  inherited Destroy;
end;

function TReportEngine.ValueOf(const Name: string; var Value: Variant): Boolean;
var
  Index: Integer;
begin
  Result := True;
  Index := FData.FieldIndex(Name);
  if (Index >= 0) and (FCurrent <> nil) then
    Value := FCurrent.Value(Index)
  else if Name = 'PAGE' then
    Value := FPageNumber
  else if Name = 'ROWS' then
    Value := FScope.Count
  else
    Result := FVariables.GetValue(Name, Value);
end;

function TReportEngine.SumOf(const Name: string): Double;
var
  Index: Integer;
begin
  Index := FData.FieldIndex(Name);
  if Index < 0 then
    raise EReportError.CreateFmt('Field %s does not exist', [Name]);
  Result := FData.SumOf(FScope, Index);
end;

procedure TReportEngine.PrintLines(Band: TBandKind);
var
  I, J, Shift: Integer;
  Line: TTemplateLine;
  Text: string;
begin
  for I := 0 to FTemplate.LineCount(Band) - 1 do
  begin
    Line := FTemplate.Line(Band, I);
    Shift := 0;     { by the fields without a mask, which push the rest of the line }
    Inc(FRow);
    FPage.SetStyle(FRow, Line.Style);
    FPage.Write(FRow, 1, '');
    for J := 0 to Line.Count - 1 do
    begin
      if Line[J].IsField then
        Text := Aligned(ValueToText(FEvaluator.Evaluate(Line[J].Text), Line[J].Decimals),
          Line[J].Width)
      else
        Text := Line[J].Text;
      FPage.Write(FRow, Line[J].Column + Shift, Text);
      if Line[J].IsField and (Line[J].Width = 0) then
        Inc(Shift, Length(Text));
    end;
  end;
end;

procedure TReportEngine.StartPage;
begin
  Inc(FPageNumber);
  FPage.Clear;
  FRow := 0;
  if FPageNumber = 1 then
    PrintLines(bkTitle);
  PrintLines(bkHeader);
end;

procedure TReportEngine.FinishPage;
begin
  if FTemplate.LineCount(bkFooter) > 0 then
  begin
    FRow := FTemplate.PageRows - FTemplate.LineCount(bkFooter);
    PrintLines(bkFooter);
  end;
  FOutput.Page(FPage);
end;

procedure TReportEngine.CheckRoom(Lines: Integer);
begin
  if FRow + Lines > FTemplate.PageRows - FTemplate.LineCount(bkFooter) then
  begin
    FinishPage;
    StartPage;
  end;
end;

procedure TReportEngine.PrintBand(Band: TBandKind);
begin
  if FTemplate.LineCount(Band) = 0 then
    Exit;
  CheckRoom(FTemplate.LineCount(Band));
  PrintLines(Band);
end;

function TReportEngine.GroupValue(Row: TRow): string;
var
  Index: Integer;
begin
  Result := '';
  if FTemplate.GroupField = '' then
    Exit;
  Index := FData.FieldIndex(FTemplate.GroupField);
  if Index < 0 then
    raise EReportError.CreateFmt('Field %s does not exist', [FTemplate.GroupField]);
  Result := ValueToText(Row.Value(Index), 0);
end;

procedure TReportEngine.PrintGroup(Rows: TList);
begin
  if (Rows.Count = 0) or (FTemplate.GroupField = '') then
    Exit;
  FScope := Rows;
  FCurrent := TRow(Rows[Rows.Count - 1]);
  PrintBand(bkGroup);
  FScope := FData.AllRows;
  Rows.Clear;
end;

procedure TReportEngine.Run(AOutput: TPageOutput);
var
  GroupRows: TList;
  I: Integer;
  Last, Value: string;
begin
  FOutput := AOutput;
  FPageNumber := 0;
  FScope := FData.AllRows;
  FCurrent := nil;
  FEvaluator := TEvaluator.Create(Self);
  GroupRows := TList.Create;
  try
    if FData.RowCount > 0 then
      FCurrent := FData.Rows[0];
    StartPage;
    Last := '';
    for I := 0 to FData.RowCount - 1 do
    begin
      Value := GroupValue(FData.Rows[I]);
      if (I > 0) and (Value <> Last) then
        PrintGroup(GroupRows);
      Last := Value;
      FCurrent := FData.Rows[I];
      PrintBand(bkDetail);
      GroupRows.Add(FCurrent);
    end;
    PrintGroup(GroupRows);
    PrintBand(bkTotal);
    FinishPage;
  finally
    GroupRows.Free;
    FreeAndNil(FEvaluator);
  end;
end;

end.
