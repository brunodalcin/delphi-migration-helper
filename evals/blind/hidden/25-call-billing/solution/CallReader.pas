unit CallReader;

interface

uses Classes, CallTypes, CallList;

type
  { Reads what the telephone exchange sent to the serial port, saved as it came.
    Each call is between STX and ETX, and the byte after ETX is the check. }
  TExchangeReader = class
  private
    FCalls: TCallList;
    FBadLines: Integer;
    procedure Line(const Text: string; Check: Byte);
    function ParseCall(const Text: string): TCall;
  public
    constructor Create(ACalls: TCallList);
    procedure ReadFile(const FileName: string);
    property BadLines: Integer read FBadLines;
  end;

implementation

uses SysUtils;

const
  STX = #2;
  ETX = #3;

constructor TExchangeReader.Create(ACalls: TCallList);
begin
  inherited Create;
  FCalls := ACalls;
end;

{ 0104 170305 083015 00325 01 55112233445
  extension, day, hour, seconds, trunk, number }
function TExchangeReader.ParseCall(const Text: string): TCall;
var
  Parts: TStringList;
  Day, Hour: Integer;
begin
  Result := nil;
  Parts := TStringList.Create;
  try
    Parts.Delimiter := ' ';
    Parts.DelimitedText := Trim(Text);
    if Parts.Count <> 6 then
      Exit;
    Day := StrToIntDef(Parts[1], -1);
    Hour := StrToIntDef(Parts[2], -1);
    if (Day < 0) or (Hour < 0) or (StrToIntDef(Parts[3], -1) < 0) then
      Exit;
    Result := TCall.Create;
    try
      Result.Extension := Parts[0];
      Result.Started := EncodeDate(2000 + Day mod 100, Day div 100 mod 100, Day div 10000) +
        EncodeTime(Hour div 10000, Hour div 100 mod 100, Hour mod 100, 0);
      Result.Seconds := StrToInt(Parts[3]);
      Result.Trunk := StrToIntDef(Parts[4], 0);
      Result.Number := Parts[5];
    except
      on EConvertError do
        FreeAndNil(Result);
    end;
  finally
    Parts.Free;
  end;
end;

procedure TExchangeReader.Line(const Text: string; Check: Byte);
var
  I: Integer;
  Sum: Byte;
  Call: TCall;
begin
  Sum := 0;
  for I := 1 to Length(Text) do
    Sum := Sum xor Ord(Text[I]);
  Call := nil;
  if (Sum or $20) = Check then
    Call := ParseCall(Text);
  if Call = nil then
    Inc(FBadLines)
  else
    FCalls.Add(Call);
end;

procedure TExchangeReader.ReadFile(const FileName: string);
var
  F: file of AnsiChar;
  Raw: AnsiChar;
  Ch: Char;
  Text: string;
  Inside, WaitCheck: Boolean;
begin
  FBadLines := 0;
  Inside := False;
  WaitCheck := False;
  Text := '';
  AssignFile(F, FileName);
  FileMode := 0;
  Reset(F);
  try
    while not Eof(F) do
    begin
      Read(F, Raw);
      Ch := Char(Raw);
      if WaitCheck then
      begin
        Line(Text, Ord(Ch));
        WaitCheck := False;
      end
      else
        case Ch of
          STX:
            begin
              if Inside then
                Inc(FBadLines);
              Inside := True;
              Text := '';
            end;
          ETX:
            begin
              WaitCheck := Inside;
              Inside := False;
            end;
        else
          if Inside then
            Text := Text + Ch;
        end;
    end;
  finally
    CloseFile(F);
    FileMode := 2;
  end;
end;

end.
