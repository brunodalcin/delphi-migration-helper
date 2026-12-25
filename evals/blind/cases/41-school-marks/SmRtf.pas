unit SmRtf;

interface

uses Classes;

type
  TRtfWriter = class
  private
    FLines: TStringList;
    procedure Add(const S: string);
  public
    constructor Create(const Font: string);
    destructor Destroy; override;
    procedure Paragraph(const Text: string; HalfPoints: Integer; Bold, Centered: Boolean);
    procedure Row(const Cells: array of string; const Widths: array of Integer);
    procedure NewPage;
    procedure SaveToFile(const FileName: string);
  end;

function RtfText(const S: string): string;

implementation

uses SysUtils;

{ Everything above 127 is written as \' with two hexadecimal digits, in the code page 1252 }
function RtfText(const S: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(S) do
    case S[I] of
      '\', '{', '}':
        Result := Result + '\' + S[I];
      #9:
        Result := Result + '\tab ';
      #10:
        Result := Result + '\line ';
      ' '..'[', ']'..'z', '|', '~':
        Result := Result + S[I];
    else
      if Ord(S[I]) > 127 then
        Result := Result + '\''' + LowerCase(IntToHex(Ord(S[I]), 2));
    end;
end;

constructor TRtfWriter.Create(const Font: string);
begin
  inherited Create;
  FLines := TStringList.Create;
  Add('{\rtf1\ansi\ansicpg1252\deff0{\fonttbl{\f0 ' + Font + ';}}');
end;

destructor TRtfWriter.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

procedure TRtfWriter.Add(const S: string);
begin
  FLines.Add(S);
end;

procedure TRtfWriter.Paragraph(const Text: string; HalfPoints: Integer; Bold, Centered: Boolean);
var
  Line: string;
begin
  Line := '\pard';
  if Centered then
    Line := Line + '\qc';
  Line := Line + '\fs' + IntToStr(HalfPoints);
  if Bold then
    Line := Line + '\b ' + RtfText(Text) + '\b0'
  else
    Line := Line + ' ' + RtfText(Text);
  Add(Line + '\par');
end;

procedure TRtfWriter.Row(const Cells: array of string; const Widths: array of Integer);
var
  Line: string;
  I, Right: Integer;
begin
  Line := '\trowd';
  Right := 0;
  for I := 0 to High(Widths) do
  begin
    Inc(Right, Widths[I]);
    Line := Line + '\cellx' + IntToStr(Right);
  end;
  Add(Line);
  Line := '\intbl\fs20';
  for I := 0 to High(Cells) do
    Line := Line + ' ' + RtfText(Cells[I]) + '\cell';
  Add(Line + '\row');
end;

procedure TRtfWriter.NewPage;
begin
  Add('\page');
end;

procedure TRtfWriter.SaveToFile(const FileName: string);
var
  Lines: TStringList;
begin
  Lines := TStringList.Create;
  try
    Lines.Assign(FLines);
    Lines.Add('}');
    Lines.SaveToFile(FileName);
  finally
    Lines.Free;
  end;
end;

end.
