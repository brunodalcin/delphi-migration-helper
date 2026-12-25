unit LibCatalog;

interface

uses Classes, LibTypes;

type
  { The books and, for each word of authors, titles and subjects, who has it }
  TCatalog = class
  private
    FBooks: TList;
    FWords: TStringList;
    FLastId: Integer;
    function GetCount: Integer;
    function GetBook(Index: Integer): TBook;
    procedure IndexBook(Book: TBook);
    function BooksOfWord(const Word: string): TList;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function NewBook: TBook;
    procedure Keep(Book: TBook);
    function Find(Id: Integer): TBook;
    function FindIsbn(const Isbn: string): TBook;

    { Puts in Found the books with all words of the query, in the order of the titles. A word
      with * at the end stands for all that begin with it. }
    procedure Search(const Query: string; Found: TList);
    property Count: Integer read GetCount;
    property Books[Index: Integer]: TBook read GetBook; default;
  end;

implementation

uses SysUtils, LibWords;

constructor TCatalog.Create;
begin
  inherited Create;
  FBooks := TList.Create;
  FWords := TStringList.Create;
  FWords.Sorted := True;
end;

destructor TCatalog.Destroy;
begin
  Clear;
  FWords.Free;
  FBooks.Free;
  inherited Destroy;
end;

procedure TCatalog.Clear;
var
  I: Integer;
begin
  for I := 0 to FWords.Count - 1 do
    FWords.Objects[I].Free;
  FWords.Clear;
  for I := 0 to FBooks.Count - 1 do
    TBook(FBooks[I]).Free;
  FBooks.Clear;
  FLastId := 0;
end;

function TCatalog.GetCount: Integer;
begin
  Result := FBooks.Count;
end;

function TCatalog.GetBook(Index: Integer): TBook;
begin
  Result := TBook(FBooks[Index]);
end;

function TCatalog.NewBook: TBook;
begin
  Result := TBook.Create(FLastId + 1);
end;

procedure TCatalog.Keep(Book: TBook);
begin
  Inc(FLastId);
  Book.Id := FLastId;
  FBooks.Add(Book);
  IndexBook(Book);
end;

function TCatalog.BooksOfWord(const Word: string): TList;
var
  Index: Integer;
begin
  if FWords.Find(Word, Index) then
    Result := TList(FWords.Objects[Index])
  else
    Result := nil;
end;

procedure TCatalog.IndexBook(Book: TBook);
var
  Words: TStringList;
  Text: string;
  I: Integer;
  List: TList;
begin
  Text := Book.Author + ' ' + Book.FullTitle;
  for I := 0 to Book.Subjects.Count - 1 do
    Text := Text + ' ' + Book.Subjects[I];
  Words := TStringList.Create;
  try
    SplitWords(Text, Words);
    for I := 0 to Words.Count - 1 do
    begin
      List := BooksOfWord(Words[I]);
      if List = nil then
      begin
        List := TList.Create;
        FWords.AddObject(Words[I], List);
      end;
      List.Add(Book);
    end;
  finally
    Words.Free;
  end;
end;

function TCatalog.Find(Id: Integer): TBook;
begin
  if (Id < 1) or (Id > Count) then
    raise ELibraryError.CreateFmt('Book %d not found', [Id]);
  Result := Books[Id - 1];
end;

function TCatalog.FindIsbn(const Isbn: string): TBook;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    Result := Books[I];
    if (Result.Isbn = Isbn) and (Isbn <> '') then
      Exit;
  end;
  Result := nil;
end;

function CompareTitles(Item1, Item2: Pointer): Integer;
begin
  Result := CompareStr(SearchForm(TBook(Item1).FullTitle), SearchForm(TBook(Item2).FullTitle));
  if Result = 0 then
    Result := TBook(Item1).Id - TBook(Item2).Id;
end;

procedure TCatalog.Search(const Query: string; Found: TList);
var
  Words: TStringList;
  I, J: Integer;
  Part: TList;
  Start: string;
begin
  Found.Clear;
  Words := TStringList.Create;
  Part := TList.Create;
  try
    SplitWords(Query, Words);
    for I := 0 to Words.Count - 1 do
    begin
      Part.Clear;
      Start := Words[I];
      if (I = Words.Count - 1) and (Copy(Trim(Query), Length(Trim(Query)), 1) = '*') then
      begin
        for J := 0 to FWords.Count - 1 do
          if Copy(FWords[J], 1, Length(Start)) = Start then
            Part.Assign(TList(FWords.Objects[J]), laOr);
      end
      else if BooksOfWord(Start) <> nil then
        Part.Assign(BooksOfWord(Start));
      if I = 0 then
        Found.Assign(Part)
      else
        for J := Found.Count - 1 downto 0 do
          if Part.IndexOf(Found[J]) < 0 then
            Found.Delete(J);
    end;
    Found.Sort(CompareTitles);
  finally
    Part.Free;
    Words.Free;
  end;
end;

end.
