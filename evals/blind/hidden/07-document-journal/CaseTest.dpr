program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, DocumentJournal;
const
  OldJournal = '02030102070609436F6E636569E7E36F060C4E6F7461209620667265746503983A08032C01060352' +
    '7569060F4E6F7461206465207265746F726E6F03FA000904701101000603416E610C2C010000436F' +
    '6E747261746F20E9436F6E747261746F20E9436F6E747261746F20E9436F6E747261746F20E9436F' +
    '6E747261746F20E9436F6E747261746F20E9436F6E747261746F20E9436F6E747261746F20E9436F' +
    '6E747261746F20E9436F6E747261746F20E9436F6E747261746F20E9436F6E747261746F20E9436F' +
    '6E747261746F20E9436F6E747261746F20E9436F6E747261746F20E9436F6E747261746F20E9436F' +
    '6E747261746F20E9436F6E747261746F20E9436F6E747261746F20E9436F6E747261746F20E9436F' +
    '6E747261746F20E9436F6E747261746F20E9436F6E747261746F20E9436F6E747261746F20E9436F' +
    '6E747261746F20E9436F6E747261746F20E9436F6E747261746F20E9436F6E747261746F20E9436F' +
    '6E747261746F20E9436F6E747261746F20E9046079FEFF080208060352756906094E6F7469666963' +
    '617202280800';
  OldIndex = '8147000070110100395500002C0100003955000008000000067D530807000000';
var
  Author, Subject, Long: string;
  I: Integer;
begin
  Author := 'Concei' + Txt([$E7, $E3]) + 'o';
  Subject := 'Nota ' + Txt([$2013]) + ' frete';
  Long := '';
  for I := 1 to 30 do
    Long := Long + 'Contrato ' + Txt([$E9]);
  RecordDocument(7, Author, Subject, 15000);
  RecordDocument(300, 'Rui', 'Nota de retorno', 250);
  RecordDocument(70000, 'Ana', Long, -100000);
  RecordDocument(8, 'Rui', 'Notificar', 40);
  Check(OpenCents('Nota ') = 15250, 'open documents by subject');
  Check(OpenCents('Nota ' + Txt([$2013])) = 15000, 'whole start of the subject counts');
  CloseDocument(300);
  Check(OpenCents('Nota') = 15000, 'closed documents do not count');
  SaveJournal('new.jrn');
  Check(ReadHex('new.jrn') = OldJournal, 'bytes of the journal');
  Check(ReadHex('new.idx') = OldIndex, 'bytes of the index');
  WriteHex('old.jrn', OldJournal);
  ClearJournal;
  LoadJournal('old.jrn');
  Check(DocumentCount = 4, 'count from the old journal');
  Check(DocumentLine(7) = '00007 ' + Author + ': ' + Subject + ' (15000) open', 'old document');
  Check(DocumentLine(300) = '00300 Rui: Nota de retorno (250) closed', 'old closed document');
  Check(DocumentLine(70000) = '70000 Ana: ' + Long + ' (-100000) open', 'old long document');
  Writeln('PASS');
end.
