unit LbQueue;

interface

uses LbTypes;

type
  TLabEvent = class
    Kind: TEventKind;
    Id: string;
    Text: string;
    Value: string;
  end;

{ The reader and the screen are in the same thread and talk with messages, so that the screen can
  paint between two events. The one who takes an event has to free it. }
procedure PostEvent(Kind: TEventKind; const Id, Text, Value: string);
function TakeEvent: TLabEvent;
procedure ClearEvents;

implementation

uses Windows, Messages;

const
  WM_LABEVENT = WM_USER + 217;

procedure PostEvent(Kind: TEventKind; const Id, Text, Value: string);
var
  Event: TLabEvent;
begin
  Event := TLabEvent.Create;
  Event.Kind := Kind;
  Event.Id := Id;
  Event.Text := Text;
  Event.Value := Value;
  if not PostThreadMessage(GetCurrentThreadId, WM_LABEVENT, Ord(Kind), Integer(Event)) then
  begin
    Event.Free;
    raise ELabError.Create('The queue of events is full');
  end;
end;

{ nil when no event is waiting }
function TakeEvent: TLabEvent;
var
  Msg: TMsg;
begin
  Result := nil;
  if PeekMessage(Msg, 0, WM_LABEVENT, WM_LABEVENT, PM_REMOVE) then
    Result := TLabEvent(Msg.lParam);
end;

procedure ClearEvents;
var
  Event: TLabEvent;
begin
  repeat
    Event := TakeEvent;
    Event.Free;
  until Event = nil;
end;

procedure MakeQueue;
var
  Msg: TMsg;
begin
  PeekMessage(Msg, 0, WM_USER, WM_USER, PM_NOREMOVE);
end;

initialization
  MakeQueue;

end.
