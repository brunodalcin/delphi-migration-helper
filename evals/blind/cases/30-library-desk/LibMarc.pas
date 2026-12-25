unit LibMarc;

interface

uses LibTypes;

{ A record of ISO 2709, as libraries exchange them. The leader has the size of the record and
  where the data begins, the directory has the tag, the size and the start of each field. }
function BookToRecord(Book: TBook): string;
procedure RecordToBook(const Text: string; Book: TBook);

const
  RecordEnd = #29;

implementation

uses SysUtils, Classes;

const
  FieldEnd = #30;
  PartMark = #31;
  LeaderSize = 24;
  EntrySize = 12;

type
  TRecordWriter = class
  private
    FDirectory: string;
    FData: string;
  public
    procedure Add(const Tag, Data: string);
    procedure AddParts(const Tag: string; const Parts: array of string);
    function Text: string;
  end;

procedure TRecordWriter.Add(const Tag, Data: string);
begin
  FDirectory := FDirectory + Tag + Format('%.4d%.5d', [Length(Data) + 1, Length(FData)]);
  FData := FData + Data + FieldEnd;
end;

{ Parts are pairs of a letter and a value; empty values are left out. }
procedure TRecordWriter.AddParts(const Tag: string; const Parts: array of string);
var
  I: Integer;
  Data: string;
begin
  Data := '';
  I := Low(Parts);
  while I < High(Parts) do
  begin
    if Parts[I + 1] <> '' then
      Data := Data + PartMark + Parts[I] + Parts[I + 1];
    Inc(I, 2);
  end;
  if Data <> '' then
    Add(Tag, '  ' + Data);
end;

function TRecordWriter.Text: string;
var
  Base: Integer;
begin
  Base := LeaderSize + Length(FDirectory) + 1;
  Result := Format('%.5dnam a22%.5d   4500', [Base + Length(FData) + 1, Base]) + FDirectory +
    FieldEnd + FData + RecordEnd;
end;

function BookToRecord(Book: TBook): string;
var
  Writer: TRecordWriter;
  I: Integer;
begin
  Writer := TRecordWriter.Create;
  try
    Writer.Add('001', Format('%.6d', [Book.Id]));
    Writer.AddParts('020', ['a', Book.Isbn]);
    Writer.AddParts('100', ['a', Book.Author]);
    Writer.AddParts('245', ['a', Book.Title, 'b', Book.Subtitle]);
    if Book.Year > 0 then
      Writer.AddParts('260', ['b', Book.Publisher, 'c', IntToStr(Book.Year)])
    else
      Writer.AddParts('260', ['b', Book.Publisher]);
    for I := 0 to Book.Subjects.Count - 1 do
      Writer.AddParts('650', ['a', Book.Subjects[I]]);
    Writer.AddParts('852', ['t', IntToStr(Book.Copies)]);
    Result := Writer.Text;
  finally
    Writer.Free;
  end;
end;

function NumberAt(const Text: string; Start, Count: Integer): Integer;
begin
  Result := StrToIntDef(Copy(Text, Start, Count), -1);
  if Result < 0 then
    raise ELibraryError.CreateFmt('Record with a wrong number: %s', [Copy(Text, 1, LeaderSize)]);
end;

function PartOf(const Field: string; Letter: Char): string;
var
  P: Integer;
begin
  Result := '';
  P := Pos(PartMark + Letter, Field);
  if P = 0 then
    Exit;
  Result := Copy(Field, P + 2, MaxInt);
  P := Pos(PartMark, Result);
  if P > 0 then
    SetLength(Result, P - 1);
end;

{ The number of the year may come with other characters, as in c1998. }
function YearOf(const Text: string): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 1 to Length(Text) do
    if (Text[I] >= '0') and (Text[I] <= '9') and (Result < 1000) then
      Result := Result * 10 + Ord(Text[I]) - Ord('0');
end;

procedure RecordToBook(const Text: string; Book: TBook);
var
  Base, Entry, Start, Size: Integer;
  Tag, Field: string;
begin
  Base := NumberAt(Text, 13, 5);
  if (NumberAt(Text, 1, 5) <> Length(Text)) or (Base > Length(Text)) or
    (Text[Length(Text)] <> RecordEnd) then
    raise ELibraryError.Create('Record with a wrong size');
  Entry := LeaderSize + 1;
  while Text[Entry] <> FieldEnd do
  begin
    Tag := Copy(Text, Entry, 3);
    Size := NumberAt(Text, Entry + 3, 4);
    Start := NumberAt(Text, Entry + 7, 5);
    Field := Copy(Text, Base + Start + 1, Size - 1);
    if Copy(Text, Base + Start + Size, 1) <> FieldEnd then
      raise ELibraryError.CreateFmt('Field %s without an end', [Tag]);
    if Tag = '020' then
      Book.Isbn := PartOf(Field, 'a')
    else if Tag = '100' then
      Book.Author := PartOf(Field, 'a')
    else if Tag = '245' then
    begin
      Book.Title := PartOf(Field, 'a');
      Book.Subtitle := PartOf(Field, 'b');
    end
    else if Tag = '260' then
    begin
      Book.Publisher := PartOf(Field, 'b');
      Book.Year := YearOf(PartOf(Field, 'c'));
    end
    else if Tag = '650' then
      Book.Subjects.Add(PartOf(Field, 'a'))
    else if Tag = '852' then
      Book.Copies := StrToIntDef(PartOf(Field, 't'), 1);
    Inc(Entry, EntrySize);
  end;
  if Book.Title = '' then
    raise ELibraryError.Create('Record without a title');
end;

end.
