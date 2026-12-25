unit ShellPath;

interface

function MatchesMask(const FileName, Mask: string): Boolean;
function ShortPath(const Path: string; Width: Integer): string;

implementation

uses Windows, SysUtils;

const
  shlwapi = 'shlwapi.dll';

function PathMatchSpec(pszFile, pszSpec: PChar): BOOL; stdcall;
  external shlwapi name 'PathMatchSpecA';
function PathCompactPathEx(pszOut, pszSrc: PChar; cchMax: UINT; dwFlags: DWORD): BOOL; stdcall;
  external shlwapi name 'PathCompactPathExA';

function MatchesMask(const FileName, Mask: string): Boolean;
begin
  Result := PathMatchSpec(PChar(ExtractFileName(FileName)), PChar(Mask));
end;

function ShortPath(const Path: string; Width: Integer): string;
var
  Buffer: array[0..MAX_PATH] of Char;
begin
  if (Length(Path) <= Width) or (Width >= MAX_PATH) then
    Result := Path
  else if PathCompactPathEx(Buffer, PChar(Path), Width + 1, 0) then
    Result := Buffer
  else
    Result := ExtractFileName(Path);
end;

end.
