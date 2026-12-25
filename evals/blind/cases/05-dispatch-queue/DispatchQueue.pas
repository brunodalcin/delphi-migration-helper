unit DispatchQueue;

interface

procedure ClearQueue;
procedure AddJob(Id, Priority: Integer; const Title: string);
function QueueSize: Integer;
function NextJob(out Id: Integer; out Title: string): Boolean;
function CountJobsWith(const Text: string): Integer;
procedure SetJobOwner(Id: Integer; Owner: Pointer);
function JobOwner(Id: Integer): Pointer;
procedure SaveQueue(const FileName: string);
procedure LoadQueue(const FileName: string);

implementation

uses JobTypes, JobHeap, JobOwners, QueueStore, TextFold;

var
  Heap: TJobHeap;
  LastOrder: Integer;

procedure ClearQueue;
begin
  Heap.Clear;
  ForgetAllOwners;
  LastOrder := 0;
end;

procedure AddJob(Id, Priority: Integer; const Title: string);
begin
  if Heap.FindId(Id) <> nil then
    raise EQueueError.CreateFmt('Job %d is already in the queue', [Id]);
  Inc(LastOrder);
  Heap.Push(TJob.Create(Id, Priority, Title, LastOrder));
end;

function QueueSize: Integer;
begin
  Result := Heap.Count;
end;

function NextJob(out Id: Integer; out Title: string): Boolean;
var
  Job: TJob;
begin
  Result := Heap.Count > 0;
  if not Result then
    Exit;
  Job := Heap.Pop;
  try
    Id := Job.Id;
    Title := Job.Title;
    ForgetOwner(Job.Id);
  finally
    Job.Free;
  end;
end;

function CountJobsWith(const Text: string): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Heap.Count - 1 do
    if TextHas(Text, Heap[I].Title) then
      Inc(Result);
end;

procedure SetJobOwner(Id: Integer; Owner: Pointer);
begin
  if Heap.FindId(Id) = nil then
    raise EQueueError.CreateFmt('Job %d is not in the queue', [Id]);
  RememberOwner(Id, Owner);
end;

function JobOwner(Id: Integer): Pointer;
begin
  Result := OwnerOf(Id);
end;

procedure SaveQueue(const FileName: string);
begin
  StoreJobs(FileName, Heap);
end;

procedure LoadQueue(const FileName: string);
var
  I: Integer;
begin
  ClearQueue;
  RestoreJobs(FileName, Heap);
  for I := 0 to Heap.Count - 1 do
    if Heap[I].Order > LastOrder then
      LastOrder := Heap[I].Order;
end;

initialization
  Heap := TJobHeap.Create;

finalization
  Heap.Free;

end.
