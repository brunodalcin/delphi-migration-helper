unit PanelLinks;

interface

uses Classes;

type
  { Which panel on the reception screen shows which room. }
  TPanelLinks = class
  private
    FLinks: TList;
    function IndexOf(Room: Integer): Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Attach(Room: Integer; Panel: Pointer);
    procedure Detach(Room: Integer);
    function PanelOf(Room: Integer): Pointer;
    function RoomOf(Panel: Pointer): Integer;
  end;

implementation

type
  PLink = ^TLink;
  TLink = record
    Room: Integer;
    Panel: Longint;
  end;

constructor TPanelLinks.Create;
begin
  inherited Create;
  FLinks := TList.Create;
end;

destructor TPanelLinks.Destroy;
var
  I: Integer;
begin
  for I := 0 to FLinks.Count - 1 do
    Dispose(PLink(FLinks[I]));
  FLinks.Free;
  inherited Destroy;
end;

function TPanelLinks.IndexOf(Room: Integer): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to FLinks.Count - 1 do
    if PLink(FLinks[I])^.Room = Room then
      Result := I;
end;

procedure TPanelLinks.Attach(Room: Integer; Panel: Pointer);
var
  Link: PLink;
begin
  Detach(Room);
  New(Link);
  Link^.Room := Room;
  Link^.Panel := Longint(Panel);
  FLinks.Add(Link);
end;

procedure TPanelLinks.Detach(Room: Integer);
var
  Index: Integer;
begin
  Index := IndexOf(Room);
  if Index >= 0 then
  begin
    Dispose(PLink(FLinks[Index]));
    FLinks.Delete(Index);
  end;
end;

function TPanelLinks.PanelOf(Room: Integer): Pointer;
var
  Index: Integer;
begin
  Result := nil;
  Index := IndexOf(Room);
  if Index >= 0 then
    Result := Pointer(PLink(FLinks[Index])^.Panel);
end;

function TPanelLinks.RoomOf(Panel: Pointer): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to FLinks.Count - 1 do
    if PLink(FLinks[I])^.Panel = Longint(Panel) then
      Result := PLink(FLinks[I])^.Room;
end;

end.
