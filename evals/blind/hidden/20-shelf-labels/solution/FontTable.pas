unit FontTable;

interface

uses Classes;

type
  TFontTable = class
  private
    FWidths: array[Byte] of Byte;
    FHeight: Integer;
  public
    constructor Create;
    procedure LoadFromFile(const FileName: string);
    function TextWidth(const Text: string; Scale: Integer): Integer;
    property Height: Integer read FHeight;
  end;

implementation

uses SysUtils;

const
  DefaultWidth = 8;
  DefaultHeight = 12;

constructor TFontTable.Create;
begin
  inherited Create;
  FillChar(FWidths, SizeOf(FWidths), DefaultWidth);
  FHeight := DefaultHeight;
end;

procedure TFontTable.LoadFromFile(const FileName: string);
var
  Stream: TFileStream;
  Height: Byte;
begin
  Stream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    Stream.ReadBuffer(Height, 1);
    Stream.ReadBuffer(FWidths, SizeOf(FWidths));
  finally
    Stream.Free;
  end;
  FHeight := Height;
end;

function TFontTable.TextWidth(const Text: string; Scale: Integer): Integer;
var
  Raw: AnsiString;
  I: Integer;
begin
  Raw := AnsiString(Text);
  Result := 0;
  for I := 1 to Length(Raw) do
    Inc(Result, FWidths[Ord(Raw[I])]);
  Result := Result * Scale;
end;

end.
