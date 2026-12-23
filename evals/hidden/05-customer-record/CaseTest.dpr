program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, CustomerRecord;
const
  OldFile = '416E612053696C7661' + '0000000000000000000000' + '43303031' + 'F4010000';
var
  Name, Code: string;
  Credit: Integer;
begin
  WriteHex('old.bin', OldFile);
  LoadCustomer('old.bin', Name, Code, Credit);
  Check(Name = 'Ana Silva', 'name from old file');
  Check(Code = 'C001', 'code from old file');
  Check(Credit = 500, 'credit from old file');
  SaveCustomer('new.bin', 'Ana Silva', 'C001', 500);
  Check(ReadHex('new.bin') = OldFile, 'saved bytes');
  Writeln('PASS');
end.
