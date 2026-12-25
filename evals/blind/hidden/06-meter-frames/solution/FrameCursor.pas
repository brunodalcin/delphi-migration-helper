unit FrameCursor;

interface

function MoveBy(Start: Pointer; Bytes: Integer): Pointer;
function BytesBetween(First, Last: Pointer): Integer;

implementation

function MoveBy(Start: Pointer; Bytes: Integer): Pointer;
begin
  Result := PAnsiChar(Start) + Bytes;
end;

function BytesBetween(First, Last: Pointer): Integer;
begin
  Result := PAnsiChar(Last) - PAnsiChar(First);
end;

end.
