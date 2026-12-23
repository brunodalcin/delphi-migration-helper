program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, Token;
begin
  Check(EncodeToken('ABC') = '1B1819', 'encoded token');
  Check(DecodeToken('1B1819') = 'ABC', 'decoded old token');
  Check(DecodeToken(EncodeToken('user=42')) = 'user=42', 'round trip');
  Writeln('PASS');
end.
