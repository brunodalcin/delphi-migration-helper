unit PkJournal;

interface

uses Classes, PkTypes;

type
  TJournalEntry = record
    Stamp: string;
    Kind: TEntryKind;
    Serial: Integer;
    Plate: string;
    Amount: TCents;
    Note: string;
  end;

  { Everything that happens goes to the journal at once, line by line. The layout is in
    docs/journal.md }
  TJournal = class
  private
    FFileName: string;
  public
    constructor Create(const AFileName: string);
    procedure Write(const Entry: TJournalEntry);
    procedure Read(Lines: TStrings);
  end;

function ParseEntry(const Line: string): TJournalEntry;

implementation

uses SysUtils;

const
  MaxLine = 200;

constructor TJournal.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
end;

procedure TJournal.Write(const Entry: TJournalEntry);
var
  F: file;
  Buffer: AnsiString;
begin
  Buffer := AnsiString(Entry.Stamp + ';' + KindCodes[Entry.Kind] + ';' + IntToStr(Entry.Serial) +
    ';' + Entry.Plate + ';' + IntToStr(Entry.Amount) + ';' + Entry.Note);
  Buffer := Copy(Buffer, 1, MaxLine - 2) + #13#10;
  AssignFile(F, FFileName);
  if FileExists(FFileName) then
    Reset(F, 1)
  else
    Rewrite(F, 1);
  try
    Seek(F, FileSize(F));
    BlockWrite(F, Buffer[1], Length(Buffer));
  finally
    CloseFile(F);
  end;
end;

procedure TJournal.Read(Lines: TStrings);
begin
  Lines.Clear;
  if FileExists(FFileName) then
    Lines.LoadFromFile(FFileName);
end;

function ParseEntry(const Line: string): TJournalEntry;
var
  Rest: string;
begin
  Rest := Line;
  Result.Stamp := CutField(Rest);
  Result.Kind := KindOfCode(CutField(Rest));
  Result.Serial := StrToInt(CutField(Rest));
  Result.Plate := CutField(Rest);
  Result.Amount := StrToInt(CutField(Rest));
  Result.Note := Rest;
end;

end.
