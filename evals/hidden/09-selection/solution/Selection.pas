unit Selection;

interface

procedure SelectItem(Item: Pointer);
function SelectedItem: Pointer;

implementation

uses HandleTypes, ItemRegistry;

var
  Current: TItemHandle;

procedure SelectItem(Item: Pointer);
begin
  Current := HandleOf(Item);
end;

function SelectedItem: Pointer;
begin
  Result := ItemOf(Current);
end;

end.
