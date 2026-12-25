unit JobOwners;

interface

procedure RememberOwner(Id: Integer; Owner: Pointer);
function OwnerOf(Id: Integer): Pointer;
procedure ForgetOwner(Id: Integer);
procedure ForgetAllOwners;

implementation

type
  TOwnerEntry = record
    Id: Integer;
    Owner: Integer;
  end;

var
  Entries: array of TOwnerEntry;

function IndexOf(Id: Integer): Integer;
begin
  Result := High(Entries);
  while (Result >= 0) and (Entries[Result].Id <> Id) do
    Dec(Result);
end;

procedure RememberOwner(Id: Integer; Owner: Pointer);
var
  Index: Integer;
begin
  Index := IndexOf(Id);
  if Index < 0 then
  begin
    Index := Length(Entries);
    SetLength(Entries, Index + 1);
    Entries[Index].Id := Id;
  end;
  Entries[Index].Owner := Integer(Owner);
end;

function OwnerOf(Id: Integer): Pointer;
var
  Index: Integer;
begin
  Index := IndexOf(Id);
  if Index < 0 then
    Result := nil
  else
    Result := Pointer(Entries[Index].Owner);
end;

procedure ForgetOwner(Id: Integer);
var
  Index: Integer;
begin
  Index := IndexOf(Id);
  if Index >= 0 then
  begin
    Entries[Index] := Entries[High(Entries)];
    SetLength(Entries, Length(Entries) - 1);
  end;
end;

procedure ForgetAllOwners;
begin
  Entries := nil;
end;

end.
