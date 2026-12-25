unit RuleTypes;

interface

uses SysUtils, Classes;

type
  ERuleError = class(Exception);

  TRule = class
  private
    FPriority: Integer;
    FPosition: Integer;
    FMask: string;
    FDepartment: string;
    FHits: Integer;
  public
    constructor Create(APriority: Integer; const AMask, ADepartment: string);
    procedure Hit;
    function Describe: string;
    property Priority: Integer read FPriority;
    property Mask: string read FMask;
    property Department: string read FDepartment;
    property Hits: Integer read FHits;
  end;

  TRuleList = class
  private
    FItems: TList;
    FSorted: Boolean;
    function GetCount: Integer;
    function GetItem(Index: Integer): TRule;
    procedure Sort;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure Add(Rule: TRule);
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TRule read GetItem; default;
  end;

implementation

constructor TRule.Create(APriority: Integer; const AMask, ADepartment: string);
begin
  inherited Create;
  if (Trim(AMask) = '') or (Trim(ADepartment) = '') then
    raise ERuleError.Create('Rule without a mask or a department');
  FPriority := APriority;
  FMask := Trim(AMask);
  FDepartment := Trim(ADepartment);
end;

procedure TRule.Hit;
begin
  Inc(FHits);
end;

function TRule.Describe: string;
begin
  Result := Format('%d %s %s', [FPriority, FMask, FDepartment]);
end;

constructor TRuleList.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TRuleList.Destroy;
begin
  Clear;
  FItems.Free;
  inherited Destroy;
end;

procedure TRuleList.Clear;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TRule(FItems[I]).Free;
  FItems.Clear;
end;

procedure TRuleList.Add(Rule: TRule);
begin
  Rule.FPosition := FItems.Add(Rule);
  FSorted := False;
end;

function TRuleList.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TRuleList.GetItem(Index: Integer): TRule;
begin
  if not FSorted then
    Sort;
  Result := TRule(FItems[Index]);
end;

procedure TRuleList.Sort;

  function ByPriority(Item1, Item2: Pointer): Integer;
  begin
    Result := TRule(Item1).FPriority - TRule(Item2).FPriority;
    if Result = 0 then
      Result := TRule(Item1).FPosition - TRule(Item2).FPosition;
  end;

var
  I: Integer;
begin
  FItems.Sort(@ByPriority);
  for I := 0 to FItems.Count - 1 do
    TRule(FItems[I]).FPosition := I;
  FSorted := True;
end;

end.
