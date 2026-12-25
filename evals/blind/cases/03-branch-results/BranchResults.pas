unit BranchResults;

interface

procedure LoadResults(const FileName: string);
function BranchCount: Integer;
function BranchLine(Index: Integer): string;
function TotalLine: string;
function BestBranch: string;

implementation

uses SysUtils, ResultTypes, ResultLoader, Ratios, ReportColumns;

const
  NameWidth = 16;
  NumberWidth = 12;
  PercentWidth = 8;

var
  Results: TResultList;

procedure LoadResults(const FileName: string);
begin
  LoadResultFile(FileName, Results);
  Results.SortByName;
end;

function BranchCount: Integer;
begin
  Result := Results.Count;
end;

function BuildLine(Item: TBranchResult): string;
begin
  Result := LeftColumn(Item.Name, NameWidth) +
    NumberColumn(Item.Sales, 2, NumberWidth) +
    NumberColumn(TargetReached(Item), 1, PercentWidth) +
    NumberColumn(SalePerOrder(Item), 2, NumberWidth) +
    NumberColumn(Conversion(Item), 1, PercentWidth);
end;

function BranchLine(Index: Integer): string;
begin
  if (Index < 0) or (Index >= Results.Count) then
    raise EResultError.CreateFmt('There is no branch %d', [Index]);
  Result := BuildLine(Results[Index]);
end;

function TotalLine: string;
var
  Total: TBranchResult;
  I: Integer;
begin
  Total := TBranchResult.Create;
  try
    Total.Name := 'TOTAL';
    for I := 0 to Results.Count - 1 do
    begin
      Total.Sales := Total.Sales + Results[I].Sales;
      Total.Target := Total.Target + Results[I].Target;
      Inc(Total.Visits, Results[I].Visits);
      Inc(Total.Orders, Results[I].Orders);
    end;
    Result := BuildLine(Total);
  finally
    Total.Free;
  end;
end;

function BestBranch: string;
var
  I: Integer;
  Best, Reached: Double;
begin
  Result := '';
  Best := 0;
  for I := 0 to Results.Count - 1 do
  begin
    Reached := TargetReached(Results[I]);
    if Reached > Best then
    begin
      Best := Reached;
      Result := Results[I].Name;
    end;
  end;
end;

initialization
  Results := TResultList.Create;

finalization
  Results.Free;

end.
