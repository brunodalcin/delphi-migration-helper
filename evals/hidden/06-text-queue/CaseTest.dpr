program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, TextQueue;
var
  Data: Pointer;
  Text: string;
begin
  Push(nil, 'first');
  Push(FakePointer, 'second message');
  Text := Pop(Data);
  Check(Text = 'second message', 'text changed');
  Check(Data = FakePointer, 'data changed');
  Text := Pop(Data);
  Check(Text = 'first', 'first text changed');
  Check(Data = nil, 'first data changed');
  Writeln('PASS');
end.
