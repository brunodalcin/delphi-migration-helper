unit MatrixPrinter;

interface

uses Classes;

type
  TPrintStyle = (psNormal, psBold, psCondensed);

  TMatrixPrinter = class
  private
    FSpool: TStream;
    FLines: Integer;
    procedure Send(const Codes: RawByteString);
  public
    constructor Create(ASpool: TStream);
    procedure Line(const Text: string; Style: TPrintStyle);
    procedure Skip(Count: Integer);
    procedure EndPage;
    property Lines: Integer read FLines;
  end;

implementation

uses Windows, SysUtils;

const
  Esc = #27;
  Reset = Esc + '@';
  BoldOn = Esc + 'E';
  BoldOff = Esc + 'F';
  CondensedOn = #15;
  CondensedOff = #18;
  NewLine = #13#10;
  FormFeed = #12;

function PrinterText(const Text: string): AnsiString;
var
  Raw: AnsiString;
begin
  Raw := AnsiString(Text);
  SetLength(Result, Length(Raw));
  if Raw <> '' then
    CharToOemA(PAnsiChar(Raw), PAnsiChar(Result));
end;

constructor TMatrixPrinter.Create(ASpool: TStream);
begin
  inherited Create;
  FSpool := ASpool;
  Send(Reset);
end;

procedure TMatrixPrinter.Send(const Codes: RawByteString);
begin
  if Codes <> '' then
    FSpool.WriteBuffer(Codes[1], Length(Codes));
end;

procedure TMatrixPrinter.Line(const Text: string; Style: TPrintStyle);
begin
  case Style of
    psBold: Send(BoldOn);
    psCondensed: Send(CondensedOn);
  end;
  Send(PrinterText(TrimRight(Text)));
  case Style of
    psBold: Send(BoldOff);
    psCondensed: Send(CondensedOff);
  end;
  Send(NewLine);
  Inc(FLines);
end;

procedure TMatrixPrinter.Skip(Count: Integer);
var
  I: Integer;
begin
  for I := 1 to Count do
    Send(NewLine);
  Inc(FLines, Count);
end;

procedure TMatrixPrinter.EndPage;
begin
  Send(FormFeed);
  FLines := 0;
end;

end.
