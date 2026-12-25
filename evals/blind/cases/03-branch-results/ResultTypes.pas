unit ResultTypes;

interface

uses SysUtils, Classes;

type
  EResultError = class(Exception);

  TBranchResult = class
  public
    Name: string;
    Sales: Double;
    Target: Double;
    Visits: Integer;
    Orders: Integer;
  end;

  TResultList = class
  private
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TBranchResult;
  public
    constructor Create;
    destructor Destroy; override;
    function Add: TBranchResult;
    procedure Clear;
    procedure SortByName;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TBranchResult read GetItem; default;
  end;

implementation

function CompareNames(A, B: Pointer): Integer;
begin
  Result := CompareText(TBranchResult(A).Name, TBranchResult(B).Name);
end;

constructor TResultList.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TResultList.Destroy;
begin
  Clear;
  FItems.Free;
  inherited Destroy;
end;

function TResultList.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TResultList.GetItem(Index: Integer): TBranchResult;
begin
  Result := TBranchResult(FItems[Index]);
end;

function TResultList.Add: TBranchResult;
begin
  Result := TBranchResult.Create;
  FItems.Add(Result);
end;

procedure TResultList.Clear;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TBranchResult(FItems[I]).Free;
  FItems.Clear;
end;

procedure TResultList.SortByName;
begin
  FItems.Sort(CompareNames);
end;

end.
