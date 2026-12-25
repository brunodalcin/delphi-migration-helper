unit EdiTypes;

interface

uses SysUtils;

type
  EEdiError = class(Exception);

  TBytes = array of Byte;

  { The service characters, as sent in the UNA segment }
  TEdiMarks = record
    Component: Char;
    Element: Char;
    Decimal: Char;
    Release: Char;
    Segment: Char;
  end;

const
  DefaultMarks: TEdiMarks = (Component: ':'; Element: '+'; Decimal: '.'; Release: '?';
    Segment: '''');

procedure EdiFail(const Reason: string; const Args: array of const);
function TrimZeros(const Text: string): string;

implementation

procedure EdiFail(const Reason: string; const Args: array of const);
begin
  raise EEdiError.CreateFmt(Reason, Args);
end;

function TrimZeros(const Text: string): string;
begin
  Result := Text;
  while (Length(Result) > 1) and (Result[1] = '0') do
    Delete(Result, 1, 1);
end;

end.
