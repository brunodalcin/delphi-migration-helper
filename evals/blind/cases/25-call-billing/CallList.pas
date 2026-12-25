unit CallList;

interface

uses Classes, CallTypes;

type
  TCallProc = procedure(Call: TCall; Data: Longint);

  { Calls in the order they started. Owns them. }
  TCallList = class
  private
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TCall;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(Call: TCall);
    procedure Clear;
    procedure Sort;
    procedure ForEach(Proc: TCallProc; Data: Longint);
    procedure ForExtension(const Extension: string; Proc: TCallProc; Data: Longint);
    function IsRepeated(Index: Integer): Boolean;
    function RemoveRepeated: Integer;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TCall read GetItem; default;
  end;

implementation

uses SysUtils;

constructor TCallList.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TCallList.Destroy;
begin
  Clear;
  FItems.Free;
  inherited Destroy;
end;

procedure TCallList.Clear;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TCall(FItems[I]).Free;
  FItems.Clear;
end;

function TCallList.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TCallList.GetItem(Index: Integer): TCall;
begin
  Result := TCall(FItems[Index]);
end;

procedure TCallList.Add(Call: TCall);
begin
  FItems.Add(Call);
end;

function CompareCalls(Item1, Item2: Pointer): Integer;
var
  Call1, Call2: TCall;
begin
  Call1 := TCall(Item1);
  Call2 := TCall(Item2);
  if Call1.Started < Call2.Started then
    Result := -1
  else if Call1.Started > Call2.Started then
    Result := 1
  else
    Result := CompareStr(Call1.Extension + Call1.Number, Call2.Extension + Call2.Number);
end;

procedure TCallList.Sort;
begin
  FItems.Sort(CompareCalls);
end;

procedure TCallList.ForEach(Proc: TCallProc; Data: Longint);
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    Proc(Items[I], Data);
end;

procedure TCallList.ForExtension(const Extension: string; Proc: TCallProc; Data: Longint);
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if Items[I].Extension = Extension then
      Proc(Items[I], Data);
end;

function TCallList.IsRepeated(Index: Integer): Boolean;
begin
  Result := (Index > 0) and (CompareCalls(Items[Index], Items[Index - 1]) = 0);
end;

{ The exchange sends the last lines again when the cable is connected. }
function TCallList.RemoveRepeated: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := Count - 1 downto 1 do
    if IsRepeated(I) then
    begin
      Items[I].Free;
      FItems.Delete(I);
      Inc(Result);
    end;
end;

end.
