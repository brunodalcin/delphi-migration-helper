program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, Selection;
begin
  SelectItem(FakePointer);
  Check(SelectedItem = FakePointer, 'item changed');
  SelectItem(nil);
  Check(SelectedItem = nil, 'nil changed');
  Writeln('PASS');
end.
