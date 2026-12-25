unit LbTypes;

interface

uses SysUtils;

type
  ELabError = class(Exception);
  EFrameError = class(ELabError);

  TResultFlag = (rfNone, rfLow, rfHigh, rfPanicLow, rfPanicHigh);
  TEventKind = (evPatient, evOrder, evResult, evEnd);

const
  FlagTexts: array[TResultFlag] of string = ('', 'L', 'H', 'LL', 'HH');

function TryValue(const Text: string; var Value: Double): Boolean;
function ValueText(Value: Double; Decimals: Integer): string;

implementation

{ The analyzer always sends a decimal point. }
function TryValue(const Text: string; var Value: Double): Boolean;
var
  Code: Integer;
begin
  Val(Trim(Text), Value, Code);
  Result := (Code = 0) and (Trim(Text) <> '');
end;

function ValueText(Value: Double; Decimals: Integer): string;
begin
  Str(Value:0:Decimals, Result);
end;

end.
