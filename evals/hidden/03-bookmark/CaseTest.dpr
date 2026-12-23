program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, Bookmark;
begin
  Remember(FakePointer);
  Check(Recall = FakePointer, 'pointer changed');
  Remember(nil);
  Check(Recall = nil, 'nil changed');
  Writeln('PASS');
end.
