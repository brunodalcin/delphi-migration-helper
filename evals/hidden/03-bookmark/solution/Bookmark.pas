unit Bookmark;

interface

procedure Remember(P: Pointer);
function Recall: Pointer;

implementation

var
  Saved: Pointer;

procedure Remember(P: Pointer);
begin
  Saved := P;
end;

function Recall: Pointer;
begin
  Result := Saved;
end;

end.
