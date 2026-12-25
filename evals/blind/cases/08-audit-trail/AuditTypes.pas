unit AuditTypes;

interface

uses SysUtils;

type
  EAuditError = class(Exception);

  TAuditEvent = class
  private
    FSequence: Integer;
    FAction: string;
    FDetails: string;
  public
    constructor Create(ASequence: Integer; const AAction, ADetails: string);
    function AsLine: string;
    property Sequence: Integer read FSequence;
    property Action: string read FAction;
    property Details: string read FDetails;
  end;

implementation

constructor TAuditEvent.Create(ASequence: Integer; const AAction, ADetails: string);
begin
  inherited Create;
  if Pos(',', AAction) > 0 then
    raise EAuditError.CreateFmt('Invalid action %s', [AAction]);
  FSequence := ASequence;
  FAction := AAction;
  FDetails := ADetails;
end;

function TAuditEvent.AsLine: string;
begin
  Result := Format('%.6d,%s', [FSequence, FAction]);
  if FDetails <> '' then
    Result := Result + ',' + FDetails;
end;

end.
