unit AuditTrail;

interface

procedure ResetTrail;
procedure Audit(const Action: string; const Args: array of const);
procedure AuditLogin(const User: string; Accepted: Boolean);
procedure AuditPayment(const Customer: string; Installments: Integer; Value: Currency);
procedure AuditGrade(const Customer: string; Grade: Char);
function PendingCount(const Action: string): Integer;
function PendingSummary: string;
procedure FlushTrail(const FileName: string);
function LastAudit(const FileName: string): string;

implementation

uses AuditTypes, AuditBuffer, AuditFile, ArgText;

var
  Buffer: TAuditBuffer;

procedure ResetTrail;
begin
  Buffer.Reset;
end;

procedure Audit(const Action: string; const Args: array of const);
begin
  Buffer.Put(Action, JoinArgs(Args));
end;

procedure AuditLogin(const User: string; Accepted: Boolean);
begin
  Audit('login', [User, Accepted]);
end;

procedure AuditPayment(const Customer: string; Installments: Integer; Value: Currency);
begin
  if Value <= 0 then
    raise EAuditError.Create('A payment needs a value');
  Audit('payment', [Customer, Installments, Value]);
end;

procedure AuditGrade(const Customer: string; Grade: Char);
begin
  Audit('grade', [Customer, Grade]);
end;

function PendingCount(const Action: string): Integer;
begin
  Result := Buffer.CountOf(Action);
end;

function PendingSummary: string;
begin
  Result := Buffer.Summary;
end;

procedure FlushTrail(const FileName: string);
begin
  Audit('flush', [Buffer.List.Count]);
  AppendEvents(FileName, Buffer);
  Buffer.Clear;
end;

function LastAudit(const FileName: string): string;
begin
  Result := LastLine(FileName);
end;

initialization
  Buffer := TAuditBuffer.Create;

finalization
  Buffer.Free;

end.
