program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, AuditTrail;
const
  OldFile = '3030303030312C6F6C640D0A3030303030312C6C6F67696E2C224A6FE36F20962022224361697861' +
    '2222222C7965730D0A3030303030322C7061796D656E742C2253696C7661222C31322C313233342E' +
    '35300D0A3030303030332C67726164652C2253696C7661222C2242220D0A3030303030342C6C6F67' +
    '696E2C22616E61222C6E6F0D0A3030303030352C666C7573682C340D0A';
  OldStart = '3030303030312C6F6C640D0A';
var
  User: string;
begin
  User := 'Jo' + Txt([$E3]) + 'o ' + Txt([$2013]) + ' "Caixa"';
  AuditLogin(User, True);
  AuditPayment('Silva', 12, 1234.5);
  AuditGrade('Silva', 'B');
  AuditLogin('ana', False);
  Check(PendingCount('LOGIN') = 2, 'pending logins');
  Check(PendingSummary = '4,3,"grade,login,payment"', 'summary');
  WriteHex('trail.txt', OldStart);
  FlushTrail('trail.txt');
  Check(ReadHex('trail.txt') = OldFile, 'bytes of the file');
  Check(LastAudit('trail.txt') = '000005,flush,4', 'last line');
  Check(PendingSummary = '0,0,""', 'empty summary');
  AuditPayment('Souza', 1, 0.5);
  FlushTrail('trail.txt');
  Check(LastAudit('trail.txt') = '000007,flush,1', 'sequence goes on');
  Writeln('PASS');
end.
