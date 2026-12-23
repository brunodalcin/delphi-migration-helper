unit Runner;

{ Runs every case in its own process, because old code may corrupt memory or stop the program. }

interface

type
  TCaseProc = procedure;

procedure AddCase(const Name: string; Proc: TCaseProc);
procedure AddSkipped(const Name: string);
procedure RunAll(const ProjectName: string);

implementation

uses Windows, SysUtils, Classes;

const
  TimeLimit = 20000;
  Bits = SizeOf(Pointer) * 8;

type
  TCase = record
    Name: string;
    Proc: TCaseProc;
    Skipped: Boolean;
  end;

var
  Cases: array[0..63] of TCase;
  CaseCount: Integer = 0;

procedure Add(const Name: string; Proc: TCaseProc; Skipped: Boolean);
begin
  Cases[CaseCount].Name := Name;
  Cases[CaseCount].Proc := Proc;
  Cases[CaseCount].Skipped := Skipped;
  Inc(CaseCount);
end;

procedure AddCase(const Name: string; Proc: TCaseProc);
begin
  Add(Name, Proc, False);
end;

procedure AddSkipped(const Name: string);
begin
  Add(Name, nil, True);
end;

function CompilerName: string;
begin
  {$IFDEF FPC}
  Result := 'Free Pascal';
  {$ELSE}
  Result := 'Delphi, CompilerVersion ' + IntToStr(Trunc(CompilerVersion)) + '.' +
    IntToStr(Round(Frac(CompilerVersion) * 10));
  {$ENDIF}
end;

{ Starts this program again for one case. Its output goes to a file. }
function RunChild(const CaseName, Folder, OutputFile: UnicodeString; out ExitCode: DWORD): Boolean;
var
  Security: TSecurityAttributes;
  Startup: TStartupInfoW;
  Process: TProcessInformation;
  Output: THandle;
  Command: UnicodeString;
begin
  Result := False;
  ExitCode := DWORD(-1);
  FillChar(Security, SizeOf(Security), 0);
  Security.nLength := SizeOf(Security);
  Security.bInheritHandle := True;
  Output := CreateFileW(PWideChar(OutputFile), GENERIC_WRITE, FILE_SHARE_READ, @Security,
    CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
  if Output = INVALID_HANDLE_VALUE then
    Exit;
  try
    FillChar(Startup, SizeOf(Startup), 0);
    FillChar(Process, SizeOf(Process), 0);
    Startup.cb := SizeOf(Startup);
    Startup.dwFlags := STARTF_USESTDHANDLES;
    Startup.hStdOutput := Output;
    Startup.hStdError := Output;
    Command := '"' + UnicodeString(ParamStr(0)) + '" ' + CaseName;
    UniqueString(Command);
    if not CreateProcessW(nil, PWideChar(Command), nil, nil, True, CREATE_NO_WINDOW, nil,
      PWideChar(Folder), Startup, Process) then
      Exit;
    try
      if WaitForSingleObject(Process.hProcess, TimeLimit) <> WAIT_OBJECT_0 then
      begin
        TerminateProcess(Process.hProcess, 99);
        WaitForSingleObject(Process.hProcess, 5000);
      end;
      Result := GetExitCodeProcess(Process.hProcess, ExitCode);
    finally
      CloseHandle(Process.hThread);
      CloseHandle(Process.hProcess);
    end;
  finally
    CloseHandle(Output);
  end;
end;

function FirstLine(const FileName: string): string;
var
  Lines: TStringList;
begin
  Result := '';
  if not FileExists(FileName) then
    Exit;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    if Lines.Count > 0 then
      Result := Trim(Lines[0]);
  finally
    Lines.Free;
  end;
end;

{ Removes the temporary folder that RunAll created for one case. }
procedure Clean(const Folder: string);
var
  Found: TSearchRec;
begin
  if FindFirst(Folder + '\*', faAnyFile, Found) = 0 then
  try
    repeat
      if (Found.Attr and faDirectory) = 0 then
        SysUtils.DeleteFile(Folder + '\' + Found.Name);
    until FindNext(Found) <> 0;
  finally
    SysUtils.FindClose(Found);
  end;
  RemoveDir(Folder);
end;

{ The "results" folder beside the project, or the program's own folder when there is none. }
function ResultFolder: string;
var
  Folder: string;
  I: Integer;
begin
  Result := ExtractFilePath(ParamStr(0));
  Folder := Result;
  for I := 1 to 6 do
  begin
    if FileExists(Folder + 'Runner.pas') then
    begin
      Result := Folder + 'results\';
      ForceDirectories(Result);
      Exit;
    end;
    Folder := ExtractFilePath(ExcludeTrailingPathDelimiter(Folder));
  end;
end;

procedure RunOneCase(const Name: string);
var
  I: Integer;
begin
  SetErrorMode(SEM_FAILCRITICALERRORS or SEM_NOGPFAULTERRORBOX);
  for I := 0 to CaseCount - 1 do
    if (Cases[I].Name = Name) and not Cases[I].Skipped then
    begin
      try
        Cases[I].Proc;
      except
        on E: Exception do
        begin
          Writeln('FAIL: ', E.ClassName);
          Halt(2);
        end;
      end;
      Exit;
    end;
  Halt(3);
end;

procedure RunAll(const ProjectName: string);
var
  Report: TStringList;
  Folder, OutputFile, Line, Detail: string;
  ExitCode: DWORD;
  I, Passed: Integer;

  procedure Say(const Text: string);
  begin
    Writeln(Text);
    Report.Add(Text);
  end;

begin
  if ParamCount > 0 then
  begin
    RunOneCase(ParamStr(1));
    Exit;
  end;
  Passed := 0;
  Report := TStringList.Create;
  try
    Say(ProjectName + ', Win' + IntToStr(Bits) + ', ' + CompilerName);
    for I := 0 to CaseCount - 1 do
    begin
      if Cases[I].Skipped then
      begin
        Say('SKIP ' + Cases[I].Name + ' (does not compile for Win64)');
        Continue;
      end;
      Folder := IncludeTrailingPathDelimiter(GetEnvironmentVariable('TEMP')) +
        'delphi-migration-' + IntToStr(GetCurrentProcessId) + '-' + Cases[I].Name;
      ForceDirectories(Folder);
      OutputFile := Folder + '\output.txt';
      Detail := '';
      if not RunChild(Cases[I].Name, Folder, OutputFile, ExitCode) then
        Detail := 'could not start';
      Line := FirstLine(OutputFile);
      Clean(Folder);
      if (Detail = '') and (ExitCode = 0) and (Line = 'PASS') then
      begin
        Inc(Passed);
        Say('PASS ' + Cases[I].Name);
      end
      else
      begin
        if Detail = '' then
          Detail := 'exit ' + IntToStr(Int64(ExitCode)) + ' ' + Line;
        Say('FAIL ' + Cases[I].Name + ' (' + Detail + ')');
      end;
    end;
    Say(IntToStr(Passed) + ' of ' + IntToStr(CaseCount) + ' passed');
    Report.SaveToFile(ResultFolder + ProjectName + '-Win' + IntToStr(Bits) + '.txt');
  finally
    Report.Free;
  end;
  Writeln('Press Enter to close.');
  Readln;
end;

end.
