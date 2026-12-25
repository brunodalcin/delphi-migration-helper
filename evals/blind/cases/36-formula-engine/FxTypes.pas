unit FxTypes;

interface

uses SysUtils;

type
  EFormulaError = class(Exception);
  ESyntaxError = class(EFormulaError);
  { Its message is what the cell shows, such as #REF! }
  ECellError = class(EFormulaError);

  TValueKind = (vkNumber, vkText);

  TValue = record
    Kind: TValueKind;
    Number: Double;
    Text: string;
  end;

  TValues = array of TValue;

const
  DivisionText = '#DIV/0!';
  NumberErrorText = '#NUM!';
  NameErrorText = '#NAME?';
  ReferenceText = '#REF!';
  ValueErrorText = '#VALUE!';

function NumberValue(Number: Double): TValue;
function TextValue(const Text: string): TValue;
function BooleanValue(Flag: Boolean): TValue;

implementation

function NumberValue(Number: Double): TValue;
begin
  Result.Kind := vkNumber;
  Result.Number := Number;
  Result.Text := '';
end;

function TextValue(const Text: string): TValue;
begin
  Result.Kind := vkText;
  Result.Number := 0;
  Result.Text := Text;
end;

function BooleanValue(Flag: Boolean): TValue;
begin
  Result := NumberValue(Ord(Flag));
end;

end.
