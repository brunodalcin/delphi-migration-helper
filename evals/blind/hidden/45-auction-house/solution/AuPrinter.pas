unit AuPrinter;

interface

uses Classes;

type
  { The matrix printer of the desk has the characters of DOS, code page 850 }
  TSlipPrinter = class
  private
    FLines: TStringList;
    function Translate(const S: string): string;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Line(const S: string);
    procedure Title(const S: string);
    procedure Box(const S: string);
    procedure Rule;
    procedure PrintTo(const Device: string);
  end;

implementation

uses SysUtils;

const
  SlipWidth = 48;
  Esc = #27;
  WideOn = #14;
  WideOff = #20;
  { Each pair is a letter of Windows and its code in the printer }
  Letters: array[0..13] of record
    Letter: Char;
    Code: Byte;
  end = (
    (Letter: #225; Code: 160), (Letter: #224; Code: 133), (Letter: #226; Code: 131),
    (Letter: #227; Code: 198), (Letter: #231; Code: 135), (Letter: #233; Code: 130),
    (Letter: #234; Code: 136), (Letter: #237; Code: 161), (Letter: #243; Code: 162),
    (Letter: #244; Code: 147), (Letter: #245; Code: 228), (Letter: #250; Code: 163),
    (Letter: #252; Code: 129), (Letter: #199; Code: 128));

constructor TSlipPrinter.Create;
begin
  inherited Create;
  FLines := TStringList.Create;
end;

destructor TSlipPrinter.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

function PrinterChar(C: Char): Char;
var
  I: Integer;
begin
  Result := C;
  if C < #127 then
    Exit;
  Result := '?';
  for I := 0 to High(Letters) do
    if Letters[I].Letter = C then
      Result := Chr(Letters[I].Code);
end;

function TSlipPrinter.Translate(const S: string): string;
var
  I: Integer;
begin
  Result := S;
  for I := 1 to Length(Result) do
    Result[I] := PrinterChar(Result[I]);
end;

procedure TSlipPrinter.Line(const S: string);
begin
  FLines.Add(Translate(Copy(S, 1, SlipWidth)));
end;

procedure TSlipPrinter.Title(const S: string);
begin
  FLines.Add(WideOn + Translate(Copy(S, 1, SlipWidth div 2)) + WideOff);
end;

{ A frame with the lines of the printer }
procedure TSlipPrinter.Box(const S: string);
var
  Text: string;
begin
  Text := ' ' + Translate(Copy(S, 1, SlipWidth - 4)) + ' ';
  FLines.Add(#218 + StringOfChar(#196, Length(Text)) + #191);
  FLines.Add(#179 + Text + #179);
  FLines.Add(#192 + StringOfChar(#196, Length(Text)) + #217);
end;

procedure TSlipPrinter.Rule;
begin
  FLines.Add(StringOfChar(#196, SlipWidth));
end;

{ Device is a port such as LPT1 or a file }
procedure TSlipPrinter.PrintTo(const Device: string);
var
  F: TFileStream;
  Text: string;
  Bytes: array of Byte;
  I: Integer;
begin
  Text := Esc + '@';
  for I := 0 to FLines.Count - 1 do
    Text := Text + FLines[I] + #13#10;
  Text := Text + #12;
  SetLength(Bytes, Length(Text));
  for I := 1 to Length(Text) do
    Bytes[I - 1] := Ord(Text[I]);
  F := TFileStream.Create(Device, fmCreate);
  try
    F.WriteBuffer(Bytes[0], Length(Bytes));
  finally
    F.Free;
  end;
end;

end.
