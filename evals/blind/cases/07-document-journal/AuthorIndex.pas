unit AuthorIndex;

interface

uses JournalTypes;

procedure WriteAuthorIndex(const FileName: string; Entries: TDocEntries);

implementation

uses SysUtils, Classes, TextMatch;

type
  TIndexRec = packed record
    Key: Cardinal;
    Number: Integer;
  end;

procedure WriteAuthorIndex(const FileName: string; Entries: TDocEntries);
var
  F: TFileStream;
  Recs: array of TIndexRec;
  Rec: TIndexRec;
  I, J: Integer;
begin
  SetLength(Recs, Entries.Count);
  for I := 0 to Entries.Count - 1 do
  begin
    Rec.Key := TextKey(Entries[I].Author);
    Rec.Number := Entries[I].Number;
    J := I;
    while (J > 0) and (Recs[J - 1].Key > Rec.Key) do
    begin
      Recs[J] := Recs[J - 1];
      Dec(J);
    end;
    Recs[J] := Rec;
  end;
  F := TFileStream.Create(FileName, fmCreate);
  try
    for I := 0 to High(Recs) do
      F.WriteBuffer(Recs[I], SizeOf(Rec));
  finally
    F.Free;
  end;
end;

end.
