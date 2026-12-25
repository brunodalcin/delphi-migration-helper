unit CsEval;

interface

uses CsTypes, CsNodes;

{ Calculates one formula. Error is ceNone when the result is good. }
function Evaluate(Node: TNode; Source: TValueSource; var Error: TCellError): Double;

implementation

uses SysUtils, Math;

function Evaluate(Node: TNode; Source: TValueSource; var Error: TCellError): Double;
begin
  Error := ceNone;
  try
    Result := Node.Value(Source);
    Exit;
  except
    on E: ECellError do
      Error := E.Code;
    on EZeroDivide do
      Error := ceDivZero;
    on EOverflow do
      Error := ceNumber;
    on EInvalidOp do
      Error := ceNumber;
  end;
  Result := 0;
end;

initialization
  SetExceptionMask([exDenormalized, exUnderflow, exPrecision]);

end.
