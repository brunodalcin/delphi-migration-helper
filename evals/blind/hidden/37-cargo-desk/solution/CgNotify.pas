unit CgNotify;

interface

uses CgTypes, CgManifest;

type
  TStatusEvent = procedure(Container: TContainer; Before: TContainerStatus) of object;

  { Parts of the program that want to know when the status of a container changes }
  TStatusNews = class
  private
    FListeners: array of TStatusEvent;
    FCount: Integer;
    function IndexOf(Listener: TStatusEvent): Integer;
  public
    procedure Add(Listener: TStatusEvent);
    procedure Remove(Listener: TStatusEvent);
    procedure Change(Container: TContainer; Status: TContainerStatus);
    property Count: Integer read FCount;
  end;

implementation

uses SysUtils;

function SameMethod(const A, B: TMethod): Boolean;
begin
  Result := (A.Code = B.Code) and (A.Data = B.Data);
end;

function TStatusNews.IndexOf(Listener: TStatusEvent): Integer;
begin
  for Result := 0 to FCount - 1 do
    if SameMethod(TMethod(FListeners[Result]), TMethod(Listener)) then
      Exit;
  Result := -1;
end;

{ Who asks twice is told once. }
procedure TStatusNews.Add(Listener: TStatusEvent);
begin
  if IndexOf(Listener) >= 0 then
    Exit;
  if FCount = Length(FListeners) then
    SetLength(FListeners, FCount + 8);
  FListeners[FCount] := Listener;
  Inc(FCount);
end;

procedure TStatusNews.Remove(Listener: TStatusEvent);
var
  Index, I: Integer;
begin
  Index := IndexOf(Listener);
  if Index < 0 then
    Exit;
  Dec(FCount);
  for I := Index to FCount - 1 do
    FListeners[I] := FListeners[I + 1];
end;

procedure TStatusNews.Change(Container: TContainer; Status: TContainerStatus);
var
  Before: TContainerStatus;
  I: Integer;
begin
  Before := Container.Status;
  if Before = Status then
    Exit;
  Container.Status := Status;
  for I := 0 to FCount - 1 do
    FListeners[I](Container, Before);
end;

end.
