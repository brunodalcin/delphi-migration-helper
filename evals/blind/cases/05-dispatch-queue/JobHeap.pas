unit JobHeap;

interface

uses Classes, JobTypes;

type
  TJobHeap = class
  private
    FList: TList;
    procedure SiftUp(Index: Integer);
    procedure SiftDown(Index: Integer);
    function GetCount: Integer;
    function GetItem(Index: Integer): TJob;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure Push(Job: TJob);
    function Pop: TJob;
    function FindId(Id: Integer): TJob;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TJob read GetItem; default;
  end;

implementation

constructor TJobHeap.Create;
begin
  inherited Create;
  FList := TList.Create;
  FList.Capacity := 64;
end;

destructor TJobHeap.Destroy;
begin
  Clear;
  FList.Free;
  inherited Destroy;
end;

procedure TJobHeap.Clear;
var
  I: Integer;
begin
  for I := 0 to FList.Count - 1 do
    TJob(FList[I]).Free;
  FList.Clear;
end;

function TJobHeap.GetCount: Integer;
begin
  Result := FList.Count;
end;

function TJobHeap.GetItem(Index: Integer): TJob;
begin
  Result := TJob(FList[Index]);
end;

procedure TJobHeap.SiftUp(Index: Integer);
var
  Parent: Integer;
  Job: TJob;
begin
  Job := TJob(FList.List^[Index]);
  while Index > 0 do
  begin
    Parent := (Index - 1) div 2;
    if not Job.Before(TJob(FList.List^[Parent])) then
      Break;
    FList.List^[Index] := FList.List^[Parent];
    Index := Parent;
  end;
  FList.List^[Index] := Job;
end;

procedure TJobHeap.SiftDown(Index: Integer);
var
  Child: Integer;
  Job: TJob;
begin
  Job := TJob(FList.List^[Index]);
  while True do
  begin
    Child := Index * 2 + 1;
    if Child >= FList.Count then
      Break;
    if (Child + 1 < FList.Count) and
      TJob(FList.List^[Child + 1]).Before(TJob(FList.List^[Child])) then
      Inc(Child);
    if not TJob(FList.List^[Child]).Before(Job) then
      Break;
    FList.List^[Index] := FList.List^[Child];
    Index := Child;
  end;
  FList.List^[Index] := Job;
end;

procedure TJobHeap.Push(Job: TJob);
begin
  SiftUp(FList.Add(Job));
end;

function TJobHeap.Pop: TJob;
begin
  if FList.Count = 0 then
    raise EQueueError.Create('The queue is empty');
  Result := TJob(FList[0]);
  FList[0] := FList.Last;
  FList.Delete(FList.Count - 1);
  if FList.Count > 1 then
    SiftDown(0);
end;

function TJobHeap.FindId(Id: Integer): TJob;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to FList.Count - 1 do
    if Items[I].Id = Id then
    begin
      Result := Items[I];
      Break;
    end;
end;

end.
