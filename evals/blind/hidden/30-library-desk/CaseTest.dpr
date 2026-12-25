program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, LibraryDesk;
const
  Eol = #13#10;

procedure SaveText(const FileName, Text: string);
var
  F: TextFile;
begin
  AssignFile(F, FileName);
  Rewrite(F);
  Write(F, Text);
  CloseFile(F);
end;

function ImportRefused(const FileName: string): Boolean;
begin
  Result := False;
  try
    ImportRecords(FileName);
  except
    on Exception do
      Result := True;
  end;
end;

function LoanRefused(BookId, ReaderId: Integer; Day: TDateTime): Boolean;
begin
  Result := False;
  try
    LendBook(BookId, ReaderId, Day);
  except
    on Exception do
      Result := True;
  end;
end;

function PaymentRefused(const Slip: string): Boolean;
begin
  Result := False;
  try
    PaySlip(Slip);
  except
    on Exception do
      Result := True;
  end;
end;

var
  Dash, Euro, Author, Title, Joao, Remarks, Text: string;
  March: TDateTime;
  I: Integer;
begin
  Dash := Txt([$2013]);
  Euro := Txt([$20AC]);
  Author := 'Queir' + Txt([$F3]) + 's, E' + Txt([$E7]) + 'a de';
  Title := 'Os Maias ' + Dash + ' edi' + Txt([$E7, $E3]) + 'o';
  Joao := 'Jo' + Txt([$E3]) + 'o Prado';
  Remarks := 'Pagou ' + Euro + ' 5 ' + Dash + ' n' + Txt([$E3]) + 'o emprestar';
  March := EncodeDate(2004, 3, 1);

  OpenLibrary(40521);
  Check(AddBook('978-85-01-04001-5', Author, Title, 'Epis' + Txt([$F3]) + 'dios', 'Porto',
    'Romance; Portugal', 1998, 2) = 1, 'first book');
  Check(AddBook('9788572326971', 'Machado de Assis', 'Dom Casmurro', '', 'Garnier', 'Romance;Brasil', 1899,
    1) = 2, 'second book');
  Check(BookLabel(1) = '40521-000001 2G2JJK', 'label of the first book');
  Check(BookLabel(2) = '40521-000002 08M014', 'label of the second book');
  Check(BookDetails(1) = Author + '. ' + Title + ': Epis' + Txt([$F3]) +
    'dios. Porto, 1998. ISBN 9788501040015. 2 of 2 #Romance #Portugal', 'details of a book');
  Check(SearchBooks('EPISODIOS maias') = '1', 'search without accents');
  Check(SearchBooks('edi' + Txt([$E7, $E3]) + 'o de E' + Txt([$C7]) + 'A') = '1', 'search with accents');
  Check(SearchBooks('romance') = '2,1', 'order of the titles');
  Check(SearchBooks('romance bras*') = '2', 'search by the beginning of a word');
  Check(SearchBooks('romance espanha') = '', 'search that finds nothing');

  ExportRecords('maias.mrc', 'maias');
  Check(ReadHex('maias.mrc') = '30303234376E616D206132323030313231202020343530303030313030303730303030' +
    '3030323030303138303030303731303030303230303030323532343530303333303030' +
    '3435323630303031363030303738363530303031323030303934363530303031333030' +
    '3130363835323030303630303131391E3030303030311E20201F613937383835303130' +
    '34303031351E20201F615175656972F3732C2045E7612064651E20201F614F73204D61' +
    '696173209620656469E7E36F1F6245706973F364696F731E20201F62506F72746F1F63' +
    '313939381E20201F61526F6D616E63651E20201F61506F72747567616C1E20201F7432' +
    '1E1D',
    'file for other libraries');
  WriteHex('other.mrc', '30303138336E616D206132323030303937202020343530303030313030303730303030' +
    '3030323030303138303030303731303030303230303030323532343530303232303030' +
    '34353236303030313230303036373835323030303630303037391E3030303831321E20' +
    '201F61393738383530313034303031351E20201F615175656972F3732C2045E7612064' +
    '651E20201F614F73204D61696173209620656469E7E36F1E20201F62781F6331393938' +
    '1E20201F74331E1D0D0A30303230366E616D2061323230303130392020203435303030' +
    '3031303030373030303030303230303031383030303037313030303031303030303235' +
    '3234353030323830303033353236303030313430303036333635303030313330303037' +
    '373835323030303630303039301E3030303030351E20201F6139373838353335393032' +
    '3737381E20201F614CFA63696F1E20201F614F20707265E76F20962064652031302080' +
    '1F62677569611E20201F62536F6C1F63323030311E20201F6145636F6E6F6D69611E20' +
    '201F74311E1D30303130376E616D206132323030303733202020343530303030313030' +
    '3037303030303032343530303130303030303732363030303130303030313738353230' +
    '30303630303032371E3030303030361E20201F6141746C61731E20201F636331393938' +
    '1E20201F74311E1D0D0A');
  Check(ImportRecords('other.mrc') = 3, 'records of another library');
  Check(BookCount = 4, 'books after the records');
  Check(Pos(' 5 of 5 ', BookDetails(1)) > 0, 'more copies of a book');
  Check(BookDetails(3) = 'L' + Txt([$FA]) + 'cio. O pre' + Txt([$E7]) + 'o ' + Dash + ' de 10 ' +
    Euro + ': guia. Sol, 2001. ISBN 9788535902778. 1 of 1 #Economia', 'book of another library');
  Check(BookDetails(4) = '. Atlas. , 1998. ISBN . 1 of 1', 'book with little data');
  Check(SearchBooks('preco 10') = '3', 'search of a book of another library');
  WriteHex('short.mrc', '30303138336E616D206132323030303937202020343530303030313030303730303030' +
    '3030323030303138303030303731303030303230303030323532343530303232303030' +
    '34353236303030313230303036373835323030303630303037391E3030303831321E20' +
    '201F61393738383530313034303031351E20201F615175656972F3732C2045E7612064' +
    '651E20201F614F73204D61696173209620656469E7E36F1E20201F62781F6331393938' +
    '1E20201F74331E1D0D0A30303230366E616D2061323230303130392020203435303030' +
    '3031303030373030303030303230303031383030303037313030303031303030303235' +
    '3234353030323830303033353236303030313430303036333635303030313330303037' +
    '373835323030303630303039301E3030303030351E20201F6139373838353335393032' +
    '3737381E20201F614CFA63696F1E20201F614F20707265E76F20962064652031302080' +
    '1F62677569611E20201F62536F6C1F63323030311E20201F6145636F6E6F6D69611E20' +
    '201F74311E1D30303130376E616D206132323030303733202020343530303030313030' +
    '3037303030303032343530303130303030303732363030303130303030313738353230' +
    '30303630303032371E303030303036');
  Check(ImportRefused('short.mrc'), 'record that is not complete refused');
  Check(BookCount = 4, 'books after the wrong record');

  AddReader(900017, Joao, False);
  AddReader(35, 'Prof. Reis', True);
  SetRemarks(900017, Remarks);
  Check(LendBook(1, 900017, March) = EncodeDate(2004, 3, 15), 'day to come back');
  Check(LendBook(2, 35, March + 20) = EncodeDate(2004, 4, 19), 'day of a teacher, not a Sunday');
  Check(LoanRefused(2, 900017, March), 'book without copies refused');
  RenewBook(1, 900017, March + 14);
  Check(LateBooks(March + 28) = '', 'nothing is late');
  Check(LateBooks(EncodeDate(2004, 4, 20)) =
    Format('%-20s %-30s 2004-03-29  22', [Joao, Title]) + Eol +
    'Prof. Reis           Dom Casmurro                   2004-04-19   1' + Eol, 'late books');
  Check(ReturnBook(2, 35, EncodeDate(2004, 4, 21)) = 0, 'teacher without a fine');
  Check(ReturnBook(1, 900017, EncodeDate(2004, 4, 22)) = 15.75, 'fine');
  Check(LoanRefused(1, 900017, EncodeDate(2004, 4, 22)), 'reader with a debt refused');
  Check(SlipOf(900017) = '4052190001700157536', 'number of the slip');

  SaveReaders('readers.txt');
  Text := '900017|' + Joao + '|S|1575|B49099646D05B21F7979F053EE6EF587D1ACBEA98D86766E6E' + Eol + '35|Prof. Reis|T|0|' + Eol;
  SaveText('expected.txt', Text);
  Check(ReadHex('readers.txt') = ReadHex('expected.txt'), 'list of readers');
  SaveText('old.txt', '731|Ana|S|125000|9C37A4A7' + Eol + Text);
  LoadReaders('old.txt');
  Check(RemarksOf(731) = Dash + ' ' + Euro + Dash, 'remarks of an old file');
  Check(RemarksOf(900017) = Remarks, 'remarks of a reader');
  Check(DebtOf(731) = 1250, 'debt of an old file');
  Check(SlipOf(731) = '4052100073112500026', 'slip of an old debt');
  Check(PaymentRefused('4052190001700157537') and PaymentRefused('4052290001700157580'), 'wrong slips refused');
  PaySlip('4052100073100124960');
  PaySlip('4052100073101000094');
  Check(DebtOf(731) = 1137.51, 'debt after the slips of the old version');
  PaySlip('4052190001700157536');
  Check(DebtOf(900017) = 0, 'debt after the payment');

  OpenLibrary(7);
  for I := 1 to 400 do
    AddBook('', 'Autor ' + IntToStr(I), 'Cap' + Txt([$ED]) + 'tulo ' + IntToStr(I) + ' ' + Dash, '',
      'Casa', 'Geral', 1500 + I, 1);
  ExportRecords('large.mrc', 'geral');
  OpenLibrary(8);
  Check(ImportRecords('large.mrc') = 400, 'large file');
  Check(BookCount = 400, 'books of the large file');
  Text := SearchBooks('capitulo 399');
  Check(BookDetails(StrToInt(Text)) = 'Autor 399. Cap' + Txt([$ED]) + 'tulo 399 ' + Dash +
    '. Casa, 1899. ISBN . 1 of 1 #Geral', 'book of the large file');
  Writeln('PASS');
end.
