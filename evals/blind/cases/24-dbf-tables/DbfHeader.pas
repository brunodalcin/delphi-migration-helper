unit DbfHeader;

interface

uses Classes, DbfTypes, DbfFields;

type
  TDbfHeader = class
  private
    FVersion: Byte;
    FRecordCount: Integer;
    FHeaderSize: Word;
    FRecordSize: Word;
    FUpdated: TDateTime;
  public
    procedure Prepare(Fields: TDbfFields);
    procedure Save(Stream: TStream; Fields: TDbfFields);
    procedure Load(Stream: TStream; Fields: TDbfFields);
    procedure SaveCount(Stream: TStream);
    property RecordCount: Integer read FRecordCount write FRecordCount;
    property HeaderSize: Word read FHeaderSize;
    property RecordSize: Word read FRecordSize;
    property Updated: TDateTime read FUpdated write FUpdated;
    property Version: Byte read FVersion;
  end;

implementation

uses SysUtils;

type
  TFileHeader = packed record
    Version: Byte;
    Year: Byte;              { since 1900 }
    Month: Byte;
    Day: Byte;
    RecordCount: Longint;
    HeaderSize: Word;
    RecordSize: Word;
    Reserved: array[1..17] of Byte;
    Language: Byte;          { $03 is Windows-1252 }
    Reserved2: Word;
  end;

procedure TDbfHeader.Prepare(Fields: TDbfFields);
begin
  if Fields.HasMemo then
    FVersion := VersionMemo
  else
    FVersion := VersionPlain;
  FHeaderSize := SizeOf(TFileHeader) + Fields.Count * 32 + 1;
  FRecordSize := Fields.RecordSize;
end;

procedure TDbfHeader.Save(Stream: TStream; Fields: TDbfFields);
var
  Header: TFileHeader;
  Year, Month, Day: Word;
begin
  FillChar(Header, SizeOf(Header), 0);
  DecodeDate(FUpdated, Year, Month, Day);
  Header.Version := FVersion;
  Header.Year := Year - 1900;
  Header.Month := Month;
  Header.Day := Day;
  Header.RecordCount := FRecordCount;
  Header.HeaderSize := FHeaderSize;
  Header.RecordSize := FRecordSize;
  Header.Language := $03;
  Stream.Position := 0;
  Stream.WriteBuffer(Header, SizeOf(Header));
  if Fields <> nil then
    Fields.SaveToStream(Stream);
end;

procedure TDbfHeader.SaveCount(Stream: TStream);
begin
  Save(Stream, nil);
end;

procedure TDbfHeader.Load(Stream: TStream; Fields: TDbfFields);
var
  Header: TFileHeader;
begin
  Stream.Position := 0;
  if Stream.Read(Header, SizeOf(Header)) <> SizeOf(Header) then
    DbfFail('The file is too short for a table');
  if (Header.Version <> VersionPlain) and (Header.Version <> VersionMemo) then
    DbfFail('The file is not a dBase table');
  FVersion := Header.Version;
  FRecordCount := Header.RecordCount;
  FHeaderSize := Header.HeaderSize;
  FRecordSize := Header.RecordSize;
  FUpdated := EncodeDate(1900 + Header.Year, Header.Month, Header.Day);
  Fields.LoadFromStream(Stream, (FHeaderSize - SizeOf(Header) - 1) div 32);
  if Fields.RecordSize <> FRecordSize then
    DbfFail('The fields do not match the size of the record');
end;

end.
