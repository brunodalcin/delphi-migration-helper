unit ShellPath;

interface

function MatchesMask(const FileName, Mask: string): Boolean;
function ShortPath(const Path: string; Width: Integer): string;

implementation

uses Windows, SysUtils;

const
  shlwapi = 'shlwapi.dll';

function PathMatchSpec(pszFile, pszSpec: PWideChar): BOOL; stdcall;
  external shlwapi name 'PathMatchSpecW';
function PathCompactPathEx(pszOut, pszSrc: PWideChar; cchMax: UINT; dwFlags: DWORD): BOOL; stdcall;
  external shlwapi name 'PathCompactPathExW';

function MatchesMask(const FileName, Mask: string): Boolean;
begin
  Result := PathMatchSpec(PWideChar(WideString(ExtractFileName(FileName))), PWideChar(WideString(Mask)));
end;

function ShortPath(const Path: string; Width: Integer): string;
var
  Buffer: array[0..MAX_PATH] of WideChar;
begin
  if (Length(Path) <= Width) or (Width >= MAX_PATH) then
    Result := Path
  else if PathCompactPathEx(Buffer, PWideChar(WideString(Path)), Width + 1, 0) then
    Result := Buffer
  else
    Result := ExtractFileName(Path);
end;

end.
