unit JournalFile;

interface

uses JournalTypes;

procedure WriteJournal(const FileName: string; Entries: TDocEntries);
procedure ReadJournal(const FileName: string; Entries: TDocEntries);

implementation

uses SysUtils, Classes;

const
  JournalVersion = 3;
  BufferSize = 4096;

procedure WriteText(Writer: TWriter; const Text: string);
var
  Raw: AnsiString;
  Kind, Small: Byte;
  Size: Integer;
begin
  Raw := AnsiString(Text);
  Size := Length(Raw);
  if Size <= 255 then
  begin
    Kind := Ord(vaString);
    Small := Size;
    Writer.Write(Kind, 1);
    Writer.Write(Small, 1);
  end
  else
  begin
    Kind := Ord(vaLString);
    Writer.Write(Kind, 1);
    Writer.Write(Size, SizeOf(Size));
  end;
  if Size > 0 then
    Writer.Write(Raw[1], Size);
end;

procedure WriteEntry(Writer: TWriter; Entry: TDocEntry);
begin
  Writer.WriteInteger(Entry.Number);
  WriteText(Writer, Entry.Author);
  WriteText(Writer, Entry.Subject);
  Writer.WriteInteger(Entry.Cents);
  Writer.WriteBoolean(Entry.Closed);
end;

procedure ReadEntry(Reader: TReader; Entry: TDocEntry);
begin
  Entry.Number := Reader.ReadInteger;
  Entry.Author := Reader.ReadString;
  Entry.Subject := Reader.ReadString;
  Entry.Cents := Reader.ReadInteger;
  Entry.Closed := Reader.ReadBoolean;
end;

procedure WriteJournal(const FileName: string; Entries: TDocEntries);
var
  F: TFileStream;
  Writer: TWriter;
  I: Integer;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    Writer := TWriter.Create(F, BufferSize);
    try
      Writer.WriteInteger(JournalVersion);
      Writer.WriteListBegin;
      for I := 0 to Entries.Count - 1 do
        WriteEntry(Writer, Entries[I]);
      Writer.WriteListEnd;
    finally
      Writer.Free;
    end;
  finally
    F.Free;
  end;
end;

procedure ReadJournal(const FileName: string; Entries: TDocEntries);
var
  F: TFileStream;
  Reader: TReader;
begin
  Entries.Clear;
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    Reader := TReader.Create(F, BufferSize);
    try
      if Reader.ReadInteger <> JournalVersion then
        raise EJournalError.Create('The journal is from another version');
      Reader.ReadListBegin;
      while not Reader.EndOfList do
        ReadEntry(Reader, Entries.Add);
      Reader.ReadListEnd;
    finally
      Reader.Free;
    end;
  finally
    F.Free;
  end;
end;

end.
