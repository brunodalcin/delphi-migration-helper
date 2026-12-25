unit LibMarcFile;

interface

uses Windows;

type
  { The files that come from other libraries are large: they are seen through a map and each
    record is taken when it is needed. }
  TMarcFile = class
  private
    FFile: THandle;
    FMap: THandle;
    FView: PAnsiChar;
    FSize: Integer;
    FPosition: Integer;
  public
    constructor Create(const FileName: string);
    destructor Destroy; override;

    { False when there are no more records }
    function Next(var Text: string): Boolean;
    property Size: Integer read FSize;
    property Position: Integer read FPosition;
  end;

procedure WriteMarcFile(const FileName, Records: string);

implementation

uses SysUtils, LibTypes;

const
  SmallestRecord = 26;

constructor TMarcFile.Create(const FileName: string);
begin
  inherited Create;
  FFile := FileOpen(FileName, fmOpenRead or fmShareDenyWrite);
  if FFile = INVALID_HANDLE_VALUE then
    raise ELibraryError.CreateFmt('Cannot open %s', [FileName]);
  FSize := GetFileSize(FFile, nil);
  if FSize = 0 then
    Exit;
  FMap := CreateFileMapping(FFile, nil, PAGE_READONLY, 0, 0, nil);
  if FMap <> 0 then
    FView := MapViewOfFile(FMap, FILE_MAP_READ, 0, 0, 0);
  if FView = nil then
    raise ELibraryError.CreateFmt('Cannot read %s', [FileName]);
end;

destructor TMarcFile.Destroy;
begin
  if FView <> nil then
    UnmapViewOfFile(FView);
  if FMap <> 0 then
    CloseHandle(FMap);
  if FFile <> INVALID_HANDLE_VALUE then
    FileClose(FFile);
  inherited Destroy;
end;

function TMarcFile.Next(var Text: string): Boolean;
var
  Raw: AnsiString;
  Count: Integer;
begin
  { Some programs put an end of line after each record. }
  while (FPosition < FSize) and (FView[FPosition] <= ' ') do
    Inc(FPosition);
  Result := FPosition < FSize;
  if not Result then
    Exit;
  if FSize - FPosition < SmallestRecord then
    raise ELibraryError.Create('The last record is not complete');
  SetString(Raw, FView + FPosition, 5);
  Count := StrToIntDef(string(Raw), 0);
  if (Count < SmallestRecord) or (FPosition + Count > FSize) then
    raise ELibraryError.CreateFmt('Wrong size of the record at position %d', [FPosition]);
  SetString(Raw, FView + FPosition, Count);
  Text := string(Raw);
  Inc(FPosition, Count);
end;

procedure WriteMarcFile(const FileName, Records: string);
var
  F: TextFile;
begin
  AssignFile(F, FileName);
  Rewrite(F);
  try
    Write(F, Records);
  finally
    CloseFile(F);
  end;
end;

end.
