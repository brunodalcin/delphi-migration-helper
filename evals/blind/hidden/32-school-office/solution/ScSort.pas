unit ScSort;

interface

{ Sorts a block of records of the same size by an Integer key inside each record, from the
  highest to the lowest. Records with the same key keep their order. }
procedure SortRecords(Base: Pointer; Count, RecordSize, KeyOffset: Integer);

implementation

function RecordAt(Base: Pointer; Index, RecordSize: Integer): Pointer;
begin
  Result := PAnsiChar(Base) + Index * RecordSize;
end;

function KeyAt(Item: Pointer; KeyOffset: Integer): Integer;
begin
  Result := PInteger(PAnsiChar(Item) + KeyOffset)^;
end;

procedure SortRecords(Base: Pointer; Count, RecordSize, KeyOffset: Integer);
var
  Temp: Pointer;
  I, J, Key: Integer;
begin
  GetMem(Temp, RecordSize);
  try
    for I := 1 to Count - 1 do
    begin
      Move(RecordAt(Base, I, RecordSize)^, Temp^, RecordSize);
      Key := KeyAt(Temp, KeyOffset);
      J := I - 1;
      while (J >= 0) and (KeyAt(RecordAt(Base, J, RecordSize), KeyOffset) < Key) do
      begin
        Move(RecordAt(Base, J, RecordSize)^, RecordAt(Base, J + 1, RecordSize)^, RecordSize);
        Dec(J);
      end;
      Move(Temp^, RecordAt(Base, J + 1, RecordSize)^, RecordSize);
    end;
  finally
    FreeMem(Temp);
  end;
end;

end.
