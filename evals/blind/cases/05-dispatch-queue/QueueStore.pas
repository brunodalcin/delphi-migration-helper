unit QueueStore;

interface

uses JobHeap;

procedure StoreJobs(const FileName: string; Heap: TJobHeap);
procedure RestoreJobs(const FileName: string; Heap: TJobHeap);

implementation

uses SysUtils, Classes, JobTypes;

type
  TJobHead = packed record
    Id: Integer;
    Order: Integer;
    Priority: Byte;
    TitleSize: Word;
  end;

procedure StoreJobs(const FileName: string; Heap: TJobHeap);
var
  F: TFileStream;
  Head: TJobHead;
  I: Integer;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    for I := 0 to Heap.Count - 1 do
    begin
      Head.Id := Heap[I].Id;
      Head.Order := Heap[I].Order;
      Head.Priority := Heap[I].Priority;
      Head.TitleSize := Length(Heap[I].Title);
      F.WriteBuffer(Head, SizeOf(Head));
      F.WriteBuffer(PChar(Heap[I].Title)^, Head.TitleSize);
    end;
  finally
    F.Free;
  end;
end;

procedure RestoreJobs(const FileName: string; Heap: TJobHeap);
var
  F: TFileStream;
  Head: TJobHead;
  Title: string;
begin
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    while F.Position < F.Size do
    begin
      F.ReadBuffer(Head, SizeOf(Head));
      SetLength(Title, Head.TitleSize);
      F.ReadBuffer(PChar(Title)^, Head.TitleSize);
      Heap.Push(TJob.Create(Head.Id, Head.Priority, Title, Head.Order));
    end;
  finally
    F.Free;
  end;
end;

end.
