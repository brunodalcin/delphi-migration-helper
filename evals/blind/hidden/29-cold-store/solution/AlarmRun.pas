unit AlarmRun;

interface

{ Runs the program that tells people about an alarm, without a window and without waiting
  for it. In the command, %s is the text of the alarm. }
procedure RunAlarmProgram(const Command, Text: string);

implementation

uses Windows, SysUtils, ColdTypes;

function LineFor(const Command, Text: string): string;
var
  Clean: string;
  I: Integer;
begin
  Clean := Text;
  for I := 1 to Length(Clean) do
    if (Clean[I] < ' ') or (Clean[I] = '"') then
      Clean[I] := ' ';
  Result := StringReplace(Command, '%s', Clean, [rfReplaceAll]);
end;

procedure RunAlarmProgram(const Command, Text: string);
var
  Line: string;
  Code: UINT;
begin
  if Trim(Command) = '' then
    Exit;
  Line := LineFor(Command, Text);
  Code := WinExec(PAnsiChar(AnsiString(Line)), SW_HIDE);
  if Code <= 31 then
    raise EColdError.CreateFmt('The program of the alarms did not start (%d): %s', [Code, Line]);
end;

end.
