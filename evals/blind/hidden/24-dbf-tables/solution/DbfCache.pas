unit DbfCache;

interface

uses Classes;

type
  { The whole file in memory. Grows by blocks, because tables grow record by record. }
  TBlockStream = class(TMemoryStream)
  private
    FReallocations: Integer;
  protected
    function Realloc(var NewCapacity: {$IFDEF FPC}PtrInt{$ELSE}NativeInt{$ENDIF}): Pointer; override;
  public
    property Reallocations: Integer read FReallocations;
  end;

  TTableCache = class
  private
    FFileName: string;
    FStream: TBlockStream;
    FChanged: Boolean;
  public
    constructor Create(const AFileName: string; MustExist: Boolean);
    destructor Destroy; override;
    procedure Flush;
    procedure Touch;
    procedure Truncate(Size: Integer);
    property Stream: TBlockStream read FStream;
    property FileName: string read FFileName;
    property Changed: Boolean read FChanged;
  end;

implementation

uses SysUtils, DbfTypes;

const
  BlockSize = 16384;

function TBlockStream.Realloc(var NewCapacity: {$IFDEF FPC}PtrInt{$ELSE}NativeInt{$ENDIF}): Pointer;
begin
  if NewCapacity > 0 then
    NewCapacity := (NewCapacity + BlockSize - 1) div BlockSize * BlockSize;
  if NewCapacity <> Capacity then
    Inc(FReallocations);
  Result := inherited Realloc(NewCapacity);
end;

constructor TTableCache.Create(const AFileName: string; MustExist: Boolean);
begin
  inherited Create;
  FFileName := AFileName;
  FStream := TBlockStream.Create;
  if FileExists(AFileName) then
    FStream.LoadFromFile(AFileName)
  else if MustExist then
    DbfFailFmt('File %s not found', [AFileName]);
end;

destructor TTableCache.Destroy;
begin
  FStream.Free;
  inherited Destroy;
end;

procedure TTableCache.Touch;
begin
  FChanged := True;
end;

procedure TTableCache.Truncate(Size: Integer);
begin
  FStream.Size := Size;
  FChanged := True;
end;

procedure TTableCache.Flush;
begin
  if FChanged then
    FStream.SaveToFile(FFileName);
  FChanged := False;
end;

end.
