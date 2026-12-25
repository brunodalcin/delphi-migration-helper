unit LogLine;

interface

uses Classes;

type
  { The line with the loggers. The gateway leaves what it received in a file and takes what
    has to be sent from another. }
  TLogLine = class
  private
    FStream: TStream;
  public
    constructor Create(const FileName: string; Sending: Boolean);
    destructor Destroy; override;
    procedure Send(const Text: string);
    function ReceiveAll: string;
  end;

implementation

uses SysUtils;

const
  BlockSize = 512;

constructor TLogLine.Create(const FileName: string; Sending: Boolean);
begin
  inherited Create;
  if not Sending then
    FStream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite)
  else if FileExists(FileName) then
  begin
    FStream := TFileStream.Create(FileName, fmOpenReadWrite or fmShareExclusive);
    FStream.Seek(0, soFromEnd);
  end
  else
    FStream := TFileStream.Create(FileName, fmCreate);
end;

destructor TLogLine.Destroy;
begin
  FStream.Free;
  inherited Destroy;
end;

procedure TLogLine.Send(const Text: string);
begin
  if Text <> '' then
    FStream.WriteBuffer(PChar(Text)^, Length(Text));
end;

function TLogLine.ReceiveAll: string;
var
  Block: string;
  Count: Integer;
begin
  Result := '';
  repeat
    SetLength(Block, BlockSize);
    Count := FStream.Read(PChar(Block)^, BlockSize);
    SetLength(Block, Count);
    Result := Result + Block;
  until Count < BlockSize;
end;

end.
