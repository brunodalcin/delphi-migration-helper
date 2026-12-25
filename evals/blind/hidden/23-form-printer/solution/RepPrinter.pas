unit RepPrinter;

interface

uses Classes, RepTypes, RepPage;

type
  { Where the finished pages go }
  TPageOutput = class
  public
    procedure Page(Source: TReportPage); virtual; abstract;
  end;

  TTextOutput = class(TPageOutput)
  private
    FText: string;
  public
    procedure Page(Source: TReportPage); override;
    property Text: string read FText;
  end;

  { Commands ESC/P. The printer works with the OEM characters of the country. }
  TMatrixOutput = class(TPageOutput)
  private
    FStream: TStream;
    procedure Send(const Commands: array of Byte);
    procedure SendText(const Text: string);
  public
    constructor Create(AStream: TStream; PageRows: Integer);
    procedure Page(Source: TReportPage); override;
  end;

implementation

uses SysUtils, Windows;

procedure TTextOutput.Page(Source: TReportPage);
var
  Row: Integer;
begin
  for Row := 1 to Source.Used do
    FText := FText + Source.Line(Row) + #13#10;
  FText := FText + #12;
end;

constructor TMatrixOutput.Create(AStream: TStream; PageRows: Integer);
begin
  inherited Create;
  FStream := AStream;
  Send([27, 64, 27, 67, PageRows]);
end;

procedure TMatrixOutput.Send(const Commands: array of Byte);
begin
  FStream.WriteBuffer(Commands, Length(Commands));
end;

procedure TMatrixOutput.SendText(const Text: string);
var
  Oem: AnsiString;
begin
  if Text = '' then
    Exit;
  SetLength(Oem, Length(Text));
  {$IFDEF FPC}
  CharToOemBuffW(PWideChar(Text), PAnsiChar(Oem), Length(Text));
  {$ELSE}
  CharToOemBuff(PChar(Text), PAnsiChar(Oem), Length(Text));
  {$ENDIF}
  FStream.WriteBuffer(Oem[1], Length(Oem));
end;

procedure TMatrixOutput.Page(Source: TReportPage);
var
  Row: Integer;
begin
  for Row := 1 to Source.Used do
  begin
    case Source.Style(Row) of
      lsBold: Send([27, 69]);
      lsCondensed: Send([15]);
    end;
    SendText(Source.Line(Row));
    case Source.Style(Row) of
      lsBold: Send([27, 70]);
      lsCondensed: Send([18]);
    end;
    Send([13, 10]);
  end;
  Send([12]);
end;

end.
