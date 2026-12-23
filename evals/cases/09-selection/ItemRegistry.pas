unit ItemRegistry;

interface

uses HandleTypes;

function HandleOf(Item: Pointer): TItemHandle;
function ItemOf(Handle: TItemHandle): Pointer;

implementation

function HandleOf(Item: Pointer): TItemHandle;
begin
  Result := TItemHandle(Item);
end;

function ItemOf(Handle: TItemHandle): Pointer;
begin
  Result := Pointer(Handle);
end;

end.
