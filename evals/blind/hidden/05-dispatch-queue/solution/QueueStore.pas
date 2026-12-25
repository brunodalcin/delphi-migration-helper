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
  Raw: AnsiString;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    for I := 0 to Heap.Count - 1 do
    begin
      Head.Id := Heap[I].Id;
      Head.Order := Heap[I].Order;
      Head.Priority := Heap[I].Priority;
      Raw := AnsiString(Heap[I].Title);
      Head.TitleSize := Length(Raw);
      F.WriteBuffer(Head, SizeOf(Head));
      F.WriteBuffer(PAnsiChar(Raw)^, Head.TitleSize);
    end;
  finally
    F.Free;
  end;
end;

procedure RestoreJobs(const FileName: string; Heap: TJobHeap);
var
  F: TFileStream;
  Head: TJobHead;
  Title: AnsiString;
begin
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    while F.Position < F.Size do
    begin
      F.ReadBuffer(Head, SizeOf(Head));
      SetLength(Title, Head.TitleSize);
      F.ReadBuffer(PAnsiChar(Title)^, Head.TitleSize);
      Heap.Push(TJob.Create(Head.Id, Head.Priority, string(Title), Head.Order));
    end;
  finally
    F.Free;
  end;
end;

end.
