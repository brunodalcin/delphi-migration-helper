unit MailRouting;

interface

procedure ClearRouting;
procedure AddRule(Priority: Integer; const Mask, Department: string);
procedure LoadRules(const FileName: string);
function RuleCount: Integer;
function RuleText(Index: Integer): string;
function RouteFile(const FileName: string): string;
function FilesFor(const Department: string): Integer;
function ScreenName(const FileName: string; Width: Integer): string;
procedure SaveLog(const FileName: string);

implementation

uses SysUtils, RuleTypes, RuleFile, ShellPath, RouteLog;

const
  FrontDesk = 'front desk';

var
  Rules: TRuleList;
  Unrouted: Integer;

procedure ClearRouting;
begin
  Rules.Clear;
  Unrouted := 0;
  ClearLog;
end;

procedure AddRule(Priority: Integer; const Mask, Department: string);
begin
  Rules.Add(TRule.Create(Priority, Mask, Department));
end;

procedure LoadRules(const FileName: string);
begin
  ReadRules(FileName, Rules);
end;

function RuleCount: Integer;
begin
  Result := Rules.Count;
end;

function RuleText(Index: Integer): string;
begin
  Result := Rules[Index].Describe;
end;

function RouteFile(const FileName: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to Rules.Count - 1 do
    if MatchesMask(FileName, Rules[I].Mask) then
    begin
      Rules[I].Hit;
      Result := Rules[I].Department;
      Break;
    end;
  if Result = '' then
  begin
    Inc(Unrouted);
    Result := FrontDesk;
  end;
  LogRoute(FileName, Result);
end;

function FilesFor(const Department: string): Integer;
var
  I: Integer;
begin
  Result := 0;
  if SameText(Department, FrontDesk) then
    Result := Unrouted;
  for I := 0 to Rules.Count - 1 do
    if AnsiSameText(Rules[I].Department, Department) then
      Inc(Result, Rules[I].Hits);
end;

function ScreenName(const FileName: string; Width: Integer): string;
begin
  Result := ShortPath(FileName, Width);
end;

procedure SaveLog(const FileName: string);
begin
  WriteLog(FileName);
end;

initialization
  Rules := TRuleList.Create;

finalization
  Rules.Free;

end.
