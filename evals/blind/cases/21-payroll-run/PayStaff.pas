unit PayStaff;

interface

uses Classes, PayTypes;

type
  TStaff = class
  private
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TEmployee;
    function ParseLine(const Line: string): TEmployee;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(Employee: TEmployee);
    procedure Clear;
    function Find(Code: Integer): TEmployee;
    function Get(Code: Integer): TEmployee;
    procedure LoadFromFile(const FileName: string);
    procedure SortByName;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TEmployee read GetItem; default;
  end;

implementation

uses SysUtils, PayMoney;

constructor TStaff.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TStaff.Destroy;
begin
  Clear;
  FItems.Free;
  inherited Destroy;
end;

function TStaff.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TStaff.GetItem(Index: Integer): TEmployee;
begin
  Result := TEmployee(FItems[Index]);
end;

procedure TStaff.Clear;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TEmployee(FItems[I]).Free;
  FItems.Clear;
end;

function TStaff.Find(Code: Integer): TEmployee;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if Items[I].Code = Code then
    begin
      Result := Items[I];
      Exit;
    end;
  Result := nil;
end;

function TStaff.Get(Code: Integer): TEmployee;
begin
  Result := Find(Code);
  if Result = nil then
    raise EPayError.CreateFmt('Employee %d not found', [Code]);
end;

procedure TStaff.Add(Employee: TEmployee);
begin
  if Find(Employee.Code) <> nil then
  begin
    Employee.Free;
    raise EPayError.Create('Employee code used twice');
  end;
  FItems.Add(Employee);
end;

function NextField(var Line: string): string;
var
  P: Integer;
begin
  P := Pos(';', Line);
  if P = 0 then
  begin
    Result := Line;
    Line := '';
  end
  else
  begin
    Result := Copy(Line, 1, P - 1);
    Delete(Line, 1, P);
  end;
  Result := Trim(Result);
end;

{ code;name;M or H;rate;dependants;bank;branch;account }
function TStaff.ParseLine(const Line: string): TEmployee;
var
  Rest, Name, KindText: string;
  Code, Bank, Branch: Integer;
  Kind: TPayKind;
begin
  Rest := Line;
  Code := StrToInt(NextField(Rest));
  Name := NextField(Rest);
  KindText := UpperCase(NextField(Rest));
  if KindText = 'M' then
    Kind := pkMonthly
  else if KindText = 'H' then
    Kind := pkHourly
  else
    raise EPayError.CreateFmt('Employee %d: kind "%s" is not known', [Code, KindText]);
  Result := TEmployee.Create(Code, Name, Kind, ParseMoney(NextField(Rest)));
  try
    Result.Dependants := StrToIntDef(NextField(Rest), 0);
    Bank := StrToInt(NextField(Rest));
    Branch := StrToInt(NextField(Rest));
    Result.SetBankAccount(Bank, Branch, NextField(Rest));
  except
    Result.Free;
    raise;
  end;
end;

procedure TStaff.LoadFromFile(const FileName: string);
var
  Lines: TStringList;
  I: Integer;
begin
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
      if (Trim(Lines[I]) <> '') and (Lines[I][1] <> '#') then
        Add(ParseLine(Lines[I]));
  finally
    Lines.Free;
  end;
  SortByName;
end;

function CompareNames(Item1, Item2: Pointer): Integer;
begin
  Result := AnsiCompareText(TEmployee(Item1).Name, TEmployee(Item2).Name);
  if Result = 0 then
    Result := TEmployee(Item1).Code - TEmployee(Item2).Code;
end;

procedure TStaff.SortByName;
begin
  FItems.Sort(CompareNames);
end;

end.
