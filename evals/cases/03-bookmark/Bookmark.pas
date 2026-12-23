unit Bookmark;

interface

procedure Remember(P: Pointer);
function Recall: Pointer;

implementation

var
  Saved: Integer;

procedure Remember(P: Pointer);
begin
  Saved := Integer(P);
end;

function Recall: Pointer;
begin
  Result := Pointer(Saved);
end;

end.
