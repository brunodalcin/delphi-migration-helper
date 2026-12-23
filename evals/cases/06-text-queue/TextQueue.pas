unit TextQueue;

interface

procedure Push(Data: Pointer; const Text: string);
function Pop(out Data: Pointer): string;

implementation

type
  TEntry = record
    Data: Integer;
    Text: Pointer;
  end;

var
  Entries: array of TEntry;

procedure Push(Data: Pointer; const Text: string);
var
  N: Integer;
begin
  N := Length(Entries);
  SetLength(Entries, N + 1);
  Entries[N].Data := Integer(Data);
  GetMem(Entries[N].Text, Length(Text) + 1);
  FillChar(Entries[N].Text^, Length(Text) + 1, 0);
  if Text <> '' then
    Move(Text[1], Entries[N].Text^, Length(Text));
end;

function Pop(out Data: Pointer): string;
var
  N: Integer;
begin
  N := High(Entries);
  Data := Pointer(Entries[N].Data);
  Result := PChar(Entries[N].Text);
  FreeMem(Entries[N].Text);
  SetLength(Entries, N);
end;

end.
