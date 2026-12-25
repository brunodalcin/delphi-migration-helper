program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, DispatchQueue;
const
  OldFile = '0D00000004000000090700557267656E74650B00000002000000051300456E74726567612050E36F' +
    '204672616E63EA730C00000003000000050A00526F74612041209620420A00000001000000020600' +
    '436F6C6574610E000000050000000007004172717569766F';

procedure Expect(WantedId: Integer; const WantedTitle: string);
var
  Id: Integer;
  Title: string;
begin
  Check(NextJob(Id, Title), 'there is a job');
  Check(Id = WantedId, 'order of the jobs');
  Check(Title = WantedTitle, 'title of the job');
end;

var
  Bread, Dash: string;
  Id: Integer;
  Title: string;
begin
  Bread := 'Entrega P' + Txt([$E3]) + 'o Franc' + Txt([$EA]) + 's';
  Dash := 'Rota A ' + Txt([$2013]) + ' B';
  AddJob(10, 2, 'Coleta');
  AddJob(11, 5, Bread);
  AddJob(12, 5, Dash);
  AddJob(13, 9, 'Urgente');
  AddJob(14, 0, 'Arquivo');
  Check(CountJobsWith('PAO FRANCES') = 1, 'accents do not matter');
  Check(CountJobsWith('rota') = 1, 'case does not matter');
  Check(CountJobsWith(Txt([$2013])) = 1, 'dash found');
  Check(CountJobsWith(Txt([$20AC])) = 0, 'euro sign not found');
  Check(CountJobsWith(#$13) = 0, 'control character not found');
  SetJobOwner(12, FakePointer);
  Check(JobOwner(12) = FakePointer, 'owner');
  Check(JobOwner(10) = nil, 'no owner');
  SaveQueue('new.que');
  Check(ReadHex('new.que') = OldFile, 'saved bytes');
  Expect(13, 'Urgente');
  Expect(11, Bread);
  Expect(12, Dash);
  Check(JobOwner(12) = nil, 'owner forgotten');
  WriteHex('old.que', OldFile);
  LoadQueue('old.que');
  Check(QueueSize = 5, 'size from old file');
  AddJob(15, 5, 'Depois');
  Expect(13, 'Urgente');
  Expect(11, Bread);
  Expect(12, Dash);
  Expect(15, 'Depois');
  Expect(10, 'Coleta');
  Expect(14, 'Arquivo');
  Check(not NextJob(Id, Title), 'empty at the end');
  Writeln('PASS');
end.
