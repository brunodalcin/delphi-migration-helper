unit LibraryDesk;

interface

procedure OpenLibrary(Number: Integer);

{ Books. Subjects have semicolons between them. }
function AddBook(const Isbn, Author, Title, Subtitle, Publisher, Subjects: string; Year,
  Copies: Integer): Integer;
function BookCount: Integer;
function BookLabel(Id: Integer): string;
function BookDetails(Id: Integer): string;

{ The numbers of the books that have all words, with commas between them }
function SearchBooks(const Query: string): string;

{ Exchange of records with other libraries. A book that exists already, by its ISBN, only
  receives more copies. Returns the number of records of the file. }
function ImportRecords(const FileName: string): Integer;
procedure ExportRecords(const FileName, Query: string);

procedure AddReader(Id: Integer; const Name: string; Teacher: Boolean);
procedure SetRemarks(ReaderId: Integer; const Remarks: string);
function RemarksOf(ReaderId: Integer): string;
procedure SaveReaders(const FileName: string);
procedure LoadReaders(const FileName: string);

{ Returns the day when the book has to be back }
function LendBook(BookId, ReaderId: Integer; Day: TDateTime): TDateTime;
procedure RenewBook(BookId, ReaderId: Integer; Day: TDateTime);
function ReturnBook(BookId, ReaderId: Integer; Day: TDateTime): Currency;
function LateBooks(Day: TDateTime): string;

{ The number for the bank and the payment with it }
function SlipOf(ReaderId: Integer): string;
procedure PaySlip(const Slip: string);
function DebtOf(ReaderId: Integer): Currency;

implementation

uses SysUtils, Classes, LibTypes, LibCatalog, LibCodes, LibReaders, LibLoans, LibFines,
  LibMarc, LibMarcFile;

const
  Eol = #13#10;

var
  Catalog: TCatalog;
  Readers: TReaderList;
  Loans: TLoanList;
  LibraryNumber: Integer;

procedure OpenLibrary(Number: Integer);
begin
  if (Number < 1) or (Number > 99999) then
    raise ELibraryError.CreateFmt('Invalid library %d', [Number]);
  Loans.Clear;
  Readers.Clear;
  Catalog.Clear;
  LibraryNumber := Number;
end;

procedure SetSubjects(Book: TBook; Subjects: string);
var
  P: Integer;
begin
  while Subjects <> '' do
  begin
    P := Pos(';', Subjects);
    if P = 0 then
      P := Length(Subjects) + 1;
    if Trim(Copy(Subjects, 1, P - 1)) <> '' then
      Book.Subjects.Add(Trim(Copy(Subjects, 1, P - 1)));
    Delete(Subjects, 1, P);
  end;
end;

function AddBook(const Isbn, Author, Title, Subtitle, Publisher, Subjects: string; Year,
  Copies: Integer): Integer;
var
  Book: TBook;
begin
  if (Trim(Title) = '') or (Copies < 0) then
    raise ELibraryError.Create('Invalid book');
  Book := Catalog.NewBook;
  try
    if Isbn <> '' then
      Book.Isbn := CleanIsbn(Isbn);
    Book.Author := Trim(Author);
    Book.Title := Trim(Title);
    Book.Subtitle := Trim(Subtitle);
    Book.Publisher := Trim(Publisher);
    Book.Year := Year;
    Book.Copies := Copies;
    SetSubjects(Book, Subjects);
  except
    Book.Free;
    raise;
  end;
  Catalog.Keep(Book);
  Result := Book.Id;
end;

function BookCount: Integer;
begin
  Result := Catalog.Count;
end;

function BookLabel(Id: Integer): string;
var
  Book: TBook;
begin
  Book := Catalog.Find(Id);
  Result := Format('%.5d-%.6d %s', [LibraryNumber, Book.Id, BackCode(Book)]);
end;

function BookDetails(Id: Integer): string;
var
  Book: TBook;
  I: Integer;
begin
  Book := Catalog.Find(Id);
  Result := Format('%s. %s. %s, %d. ISBN %s. %d of %d', [Book.Author, Book.FullTitle,
    Book.Publisher, Book.Year, Book.Isbn, Book.Copies - Loans.CopiesInUse(Book), Book.Copies]);
  for I := 0 to Book.Subjects.Count - 1 do
    Result := Result + ' #' + Book.Subjects[I];
end;

function SearchBooks(const Query: string): string;
var
  Found: TList;
  I: Integer;
begin
  Result := '';
  Found := TList.Create;
  try
    Catalog.Search(Query, Found);
    for I := 0 to Found.Count - 1 do
    begin
      if I > 0 then
        Result := Result + ',';
      Result := Result + IntToStr(TBook(Found[I]).Id);
    end;
  finally
    Found.Free;
  end;
end;

procedure TakeRecord(const Text: string);
var
  Book, Known: TBook;
begin
  Book := Catalog.NewBook;
  try
    RecordToBook(Text, Book);
    if Book.Isbn <> '' then
      Book.Isbn := CleanIsbn(Book.Isbn);
    Known := Catalog.FindIsbn(Book.Isbn);
    if Known <> nil then
      Inc(Known.Copies, Book.Copies);
  except
    Book.Free;
    raise;
  end;
  if Known <> nil then
    Book.Free
  else
    Catalog.Keep(Book);
end;

function ImportRecords(const FileName: string): Integer;
var
  Marc: TMarcFile;
  Text: string;
begin
  Result := 0;
  Marc := TMarcFile.Create(FileName);
  try
    while Marc.Next(Text) do
    begin
      TakeRecord(Text);
      Inc(Result);
    end;
  finally
    Marc.Free;
  end;
end;

procedure ExportRecords(const FileName, Query: string);
var
  Found: TList;
  I: Integer;
  Text: string;
begin
  Text := '';
  Found := TList.Create;
  try
    Catalog.Search(Query, Found);
    for I := 0 to Found.Count - 1 do
      Text := Text + BookToRecord(TBook(Found[I]));
  finally
    Found.Free;
  end;
  WriteMarcFile(FileName, Text);
end;

procedure AddReader(Id: Integer; const Name: string; Teacher: Boolean);
begin
  Readers.Add(Id, Name, Teacher);
end;

procedure SetRemarks(ReaderId: Integer; const Remarks: string);
begin
  Readers.Find(ReaderId).Remarks := Remarks;
end;

function RemarksOf(ReaderId: Integer): string;
begin
  Result := Readers.Find(ReaderId).Remarks;
end;

procedure SaveReaders(const FileName: string);
begin
  Readers.SaveToFile(FileName);
end;

procedure LoadReaders(const FileName: string);
begin
  if Loans.Count > 0 then
    raise ELibraryError.Create('There are books lent');
  Readers.LoadFromFile(FileName);
end;

function LendBook(BookId, ReaderId: Integer; Day: TDateTime): TDateTime;
begin
  Result := Loans.Lend(Catalog.Find(BookId), Readers.Find(ReaderId), Day).Due;
end;

procedure RenewBook(BookId, ReaderId: Integer; Day: TDateTime);
begin
  Loans.Renew(Catalog.Find(BookId), Readers.Find(ReaderId), Day);
end;

function ReturnBook(BookId, ReaderId: Integer; Day: TDateTime): Currency;
begin
  Result := Loans.TakeBack(Catalog.Find(BookId), Readers.Find(ReaderId), Day);
end;

function LateBooks(Day: TDateTime): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to Loans.Count - 1 do
    if Trunc(Day) > Loans[I].Due then
      Result := Result + Format('%-20s %-30s %s %3d', [Copy(Loans[I].Reader.Name, 1, 20),
        Copy(Loans[I].Book.Title, 1, 30), DayText(Loans[I].Due),
        Trunc(Day) - Trunc(Loans[I].Due)]) + Eol;
end;

function SlipOf(ReaderId: Integer): string;
begin
  Result := SlipNumber(LibraryNumber, ReaderId, Readers.Find(ReaderId).Debt);
end;

procedure PaySlip(const Slip: string);
var
  Reader: TReader;
  Value: Currency;
begin
  if not SlipIsRight(Slip) or (StrToInt(Copy(Slip, 1, 5)) <> LibraryNumber) then
    raise ELibraryError.CreateFmt('Invalid slip %s', [Slip]);
  Reader := Readers.Find(StrToInt(Copy(Slip, 6, 6)));
  Value := StrToInt(Copy(Slip, 12, 6));
  Value := Value / 100;
  if Value > Reader.Debt then
    raise ELibraryError.CreateFmt('%s does not have this debt', [Reader.Name]);
  Reader.Debt := Reader.Debt - Value;
end;

function DebtOf(ReaderId: Integer): Currency;
begin
  Result := Readers.Find(ReaderId).Debt;
end;

initialization
  Catalog := TCatalog.Create;
  Readers := TReaderList.Create;
  Loans := TLoanList.Create;

finalization
  Loans.Free;
  Readers.Free;
  Catalog.Free;

end.
