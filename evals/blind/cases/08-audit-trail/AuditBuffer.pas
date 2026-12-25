unit AuditBuffer;

interface

uses Classes, AuditTypes;

type
  TAuditBuffer = class
  private
    FEvents: TList;
    FNames: TStringList;
    FSequence: Integer;
    function GetEvent(Index: Integer): TAuditEvent;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure Reset;
    procedure Put(const Action, Details: string);
    function CountOf(const Action: string): Integer;
    function Summary: string;
    property Events[Index: Integer]: TAuditEvent read GetEvent; default;
    property List: TList read FEvents;
  end;

implementation

uses SysUtils, ArgText;

constructor TAuditBuffer.Create;
begin
  inherited Create;
  FEvents := TList.Create;
  FNames := TStringList.Create;
  FNames.Sorted := True;
  FNames.Duplicates := dupIgnore;
end;

destructor TAuditBuffer.Destroy;
begin
  Clear;
  FNames.Free;
  FEvents.Free;
  inherited Destroy;
end;

function TAuditBuffer.GetEvent(Index: Integer): TAuditEvent;
begin
  Result := TAuditEvent(FEvents[Index]);
end;

procedure TAuditBuffer.Clear;
var
  I: Integer;
begin
  for I := 0 to FEvents.Count - 1 do
    TAuditEvent(FEvents[I]).Free;
  FEvents.Clear;
  FNames.Clear;
end;

procedure TAuditBuffer.Reset;
begin
  Clear;
  FSequence := 0;
end;

procedure TAuditBuffer.Put(const Action, Details: string);
var
  Event: TAuditEvent;
begin
  Event := TAuditEvent.Create(FSequence + 1, Action, Details);
  Inc(FSequence);
  FEvents.Add(Event);
  FNames.Add(Action);
end;

function TAuditBuffer.CountOf(const Action: string): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to FEvents.Count - 1 do
    if SameText(Events[I].Action, Action) then
      Inc(Result);
end;

function TAuditBuffer.Summary: string;
begin
  Result := JoinArgs([FEvents.Count, FNames.Count, FNames.CommaText]);
end;

end.
