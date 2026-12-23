unit TextQueue;

interface

procedure Push(Data: Pointer; const Text: string);
function Pop(out Data: Pointer): string;

implementation

type
  TEntry = record
    Data: Pointer;
    Text: string;
  end;

var
  Entries: array of TEntry;

procedure Push(Data: Pointer; const Text: string);
var
  N: Integer;
begin
  N := Length(Entries);
  SetLength(Entries, N + 1);
  Entries[N].Data := Data;
  Entries[N].Text := Text;
end;

function Pop(out Data: Pointer): string;
var
  N: Integer;
begin
  N := High(Entries);
  Data := Entries[N].Data;
  Result := Entries[N].Text;
  SetLength(Entries, N);
end;

end.
