unit DocumentJournal;

interface

procedure ClearJournal;
procedure RecordDocument(Number: Integer; const Author, Subject: string; Cents: Integer);
procedure CloseDocument(Number: Integer);
function DocumentCount: Integer;
function DocumentLine(Number: Integer): string;
function OpenCents(const SubjectStart: string): Integer;
procedure SaveJournal(const FileName: string);
procedure LoadJournal(const FileName: string);

implementation

uses SysUtils, JournalTypes, JournalFile, AuthorIndex, TextMatch;

var
  Entries: TDocEntries;

function Need(Number: Integer): TDocEntry;
begin
  Result := Entries.FindNumber(Number);
  if Result = nil then
    raise EJournalError.CreateFmt('Document %d not found', [Number]);
end;

procedure ClearJournal;
begin
  Entries.Clear;
end;

procedure RecordDocument(Number: Integer; const Author, Subject: string; Cents: Integer);
var
  Entry: TDocEntry;
begin
  if Entries.FindNumber(Number) <> nil then
    raise EJournalError.CreateFmt('Document %d already recorded', [Number]);
  Entry := Entries.Add;
  Entry.Number := Number;
  Entry.Author := Trim(Author);
  Entry.Subject := Trim(Subject);
  Entry.Cents := Cents;
end;

procedure CloseDocument(Number: Integer);
begin
  Need(Number).Closed := True;
end;

function DocumentCount: Integer;
begin
  Result := Entries.Count;
end;

function DocumentLine(Number: Integer): string;
const
  States: array[Boolean] of string = ('open', 'closed');
var
  Entry: TDocEntry;
begin
  Entry := Need(Number);
  Result := Format('%.5d %s: %s (%d) %s', [Entry.Number, Entry.Author, Entry.Subject,
    Entry.Cents, States[Entry.Closed]]);
end;

function OpenCents(const SubjectStart: string): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Entries.Count - 1 do
    if not Entries[I].Closed and StartsWith(Entries[I].Subject, SubjectStart) then
      Inc(Result, Entries[I].Cents);
end;

procedure SaveJournal(const FileName: string);
begin
  WriteJournal(FileName, Entries);
  WriteAuthorIndex(ChangeFileExt(FileName, '.idx'), Entries);
end;

procedure LoadJournal(const FileName: string);
begin
  ReadJournal(FileName, Entries);
end;

initialization
  Entries := TDocEntries.Create;

finalization
  Entries.Free;

end.
