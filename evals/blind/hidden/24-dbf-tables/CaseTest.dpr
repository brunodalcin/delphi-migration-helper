program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, DbfTable;
const
  Structure = 'NAME,C,12;CITY,C,8;DEBT,N,9,2;BORN,D;VIP,L;NOTES,M';
  OldTable = '8366051103000000E100310000000000000000000000000000000000000300004E414D45000000000000' +
    '0043000000000C0000000000000000000000000000004349545900000000000000430000000008000000000000' +
    '00000000000000000044454254000000000000004E0000000009020000000000000000000000000000424F524E' +
    '000000000000004400000000080000000000000000000000000000005649500000000000000000' +
    '4C00000000010000000000000000000000000000004E4F5445530000000000004D000000000A00000000000000' +
    '00000000000000000D204A6FE36F202020202020202049747520202020202020313233342E3530313936303032' +
    '3239542020202020202020203120416E612020202020202020202020202020202020202020202D352E30302020' +
    '20202020202020202020202020202020202043E96C69612020202020202053616C746F20202020202020202020' +
    '2020202020202020202020202020202020202020201A';
  OldIndex = '4E4458310C0003000000044E414D4500000000000002000000414E4120202020202020202003000000' +
    '43E94C494120202020202020010000004A4FE34F2020202020202020';
  MemoText = '5072' + '65E76F20636F6D62696E61646F1A1A00000000';

procedure CheckSame(const Got, Expected, What: string);
var
  I: Integer;
begin
  for I := 1 to Length(Got) do
    Check((I <= Length(Expected)) and (Got[I] = Expected[I]), What + ' near: ' + Copy(Got, I, 60));
  Check(Length(Got) = Length(Expected), What + ': length');
end;

function Names(Table: TDbfTable): string;
begin
  Result := '';
  Table.First;
  while not Table.Eof do
  begin
    Result := Result + Table.GetText('NAME') + ' ';
    Table.Next;
  end;
end;

var
  Joao, Celia, Memo, Bytes: string;
  Table, Again: TDbfTable;
  I: Integer;
  Failed: Boolean;
begin
  Joao := 'Jo' + Txt([$E3]) + 'o';
  Celia := 'C' + Txt([$E9]) + 'lia';
  Memo := 'Pre' + Txt([$E7]) + 'o combinado';

  Table := TDbfTable.CreateNew('people', Structure);
  Check((Table.Alias = 'PEOPLE') and (Table.Area = 1), 'first alias and area');
  Table.SetUpdated(EncodeDate(2002, 5, 17));
  Table.Append;
  Table.SetText('NAME', Joao);
  Table.SetText('CITY', 'Itu');
  Table.SetNumber('DEBT', 1234.5);
  Table.SetDate('BORN', EncodeDate(1960, 2, 29));
  Table.SetLogical('VIP', True);
  Table.SetText('NOTES', Memo);
  Table.Post;
  Table.Append;
  Table.SetText('NAME', 'Ana');
  Table.SetNumber('DEBT', -5);
  Table.Post;
  Table.Append;
  Table.SetText('NAME', Celia);
  Table.SetText('CITY', 'Salto');
  Table.Post;
  Table.IndexOn('NAME');
  Table.SaveIndex('people');
  Table.Flush;
  Check(Table.FieldList = 'NAME,C,12,0;CITY,C,8,0;DEBT,N,9,2;BORN,D,8,0;VIP,L,1,0;NOTES,M,10,0',
    'list of fields');
  CheckSame(ReadHex('people.dbf'), OldTable, 'table file');
  CheckSame(ReadHex('people.idx'), OldIndex, 'index file');
  Bytes := ReadHex('people.dbt');
  Check(Length(Bytes) = 2048, 'size of the memo file');
  Check(Copy(Bytes, 1, 12) = '020000000000', 'next block');
  Check(Copy(Bytes, 1025, Length(MemoText)) = MemoText, 'memo in the file');
  Table.Free;

  WriteHex('old.dbf', OldTable);
  WriteHex('old.idx', OldIndex);
  WriteHex('old.dbt', '02000000' + StringOfChar('0', 1016) + MemoText +
    StringOfChar('0', 1024 - Length(MemoText)));
  Table := TDbfTable.Open('old');
  Again := TDbfTable.Open('old.dbf');
  Check((Table.Alias = 'OLD') and (Again.Alias = 'OLD2'), 'alias of the same table');
  Check((Table.Area = 2) and (Again.Area = 3), 'areas in order');
  Again.Free;
  Check(Table.RecordCount = 3, 'records of the old table');
  Check(Table.GetText('NAME') = Joao, 'name in the old table');
  Check(Table.GetText('NOTES') = Memo, 'memo in the old table');
  Check(Table.GetNumber('DEBT') = 1234.5, 'number in the old table');
  Check(Table.GetDate('BORN') = EncodeDate(1960, 2, 29), 'date in the old table');
  Check(Table.GetLogical('VIP'), 'logical in the old table');
  Check(Names(Table) = Joao + ' Ana ' + Celia + ' ', 'order of the records');
  Table.SetIndex('old');
  Check(Names(Table) = 'Ana ' + Celia + ' ' + Joao + ' ', 'order of the old index');
  Check(Table.Seek(Celia, True) and (Table.RecNo = 3), 'search in the old index');
  Check(Table.Seek('Jo', False) and (Table.RecNo = 1), 'search by the beginning');
  Check(not Table.Seek('Jo', True), 'exact search');

  Check(Table.Seek('Ana', True), 'record to change');
  Memo := StringOfChar('x', 700) + Txt([$E9]) + StringOfChar('y', 400);
  Table.SetText('NOTES', Memo);
  Table.SetText('NAME', 'Zuleica');
  Table.Post;
  Check(Table.GetText('NOTES') = Memo, 'long memo');
  Check(Names(Table) = Celia + ' ' + Joao + ' Zuleica ', 'order after the change');
  Table.SetFilter('DEBT < 0 AND NAME $ ''zu''');
  Check(Names(Table) = 'Zuleica ', 'filter');
  Table.SetFilter('');
  Table.Go(1);
  Table.Delete;
  Check(Names(Table) = Celia + ' Zuleica ', 'deleted record');
  Table.Pack;
  Check((Table.RecordCount = 2) and (Names(Table) = Celia + ' Zuleica '), 'pack');
  Table.Flush;
  Table.Free;
  Check(Length(ReadHex('old.dbf')) = 2 * (225 + 2 * 49 + 1), 'size after pack');

  Table := TDbfTable.CreateNew('big', 'CODE,N,6;NAME,C,40');
  for I := 1 to 900 do
  begin
    Table.Append;
    Table.SetNumber('CODE', I);
    Table.SetText('NAME', 'Item ' + IntToStr(I));
    Table.Post;
  end;
  Table.Flush;
  Table.Free;
  Table := TDbfTable.Open('big');
  Check(Table.RecordCount = 900, 'many records');
  for I := 1 to 900 do
  begin
    Table.Go(I);
    Check((Table.GetNumber('CODE') = I) and (Table.GetText('NAME') = 'Item ' + IntToStr(I)),
      'record of a large table');
  end;
  Table.Free;

  Failed := False;
  WriteHex('bad.dbf', '4A' + Copy(OldTable, 3, MaxInt));
  try
    TDbfTable.Open('bad').Free;
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed, 'other files refused');
  Writeln('PASS');
end.
