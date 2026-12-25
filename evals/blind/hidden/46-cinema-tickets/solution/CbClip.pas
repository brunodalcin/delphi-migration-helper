unit CbClip;

interface

uses Windows;

{ A block of global memory with the text, ready for SetClipboardData with CF_TEXT }
function TextBlock(const S: string): HGLOBAL;

implementation

uses SysUtils, CbTypes;

function TextBlock(const S: string): HGLOBAL;
var
  Data: PAnsiChar;
  Text: AnsiString;
begin
  Text := AnsiString(S);
  Result := GlobalAlloc(GMEM_MOVEABLE or GMEM_ZEROINIT, Length(Text) + 1);
  if Result = 0 then
    raise ECinemaError.Create('No memory for the clipboard');
  Data := GlobalLock(Result);
  try
    Move(PAnsiChar(Text)^, Data^, Length(Text));
  finally
    GlobalUnlock(Result);
  end;
end;

end.
