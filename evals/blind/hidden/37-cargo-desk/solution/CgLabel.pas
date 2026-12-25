unit CgLabel;

interface

uses CgManifest, CgCountries;

{ The label for the door of a container: four lines }
function LabelText(Container: TContainer; Countries: TCountries): string;

implementation

uses SysUtils, CgTypes, CgNumbers;

type
  { The fields have the size of the boxes on the printed form. }
  TLabelForm = record
    Consignee: array[0..23] of Char;
    City: array[0..15] of Char;
    Origin: array[0..15] of Char;
    Number: array[0..13] of Char;
    Weight: Integer;
  end;

procedure FillForm(var Form: TLabelForm; Container: TContainer; Countries: TCountries);
begin
  FillChar(Form, SizeOf(Form), 0);
  Form.Weight := Container.Weight;
  StrPLCopy(Form.Number, ShownNumber(Container.Number), High(Form.Number));
  StrPLCopy(Form.Origin, Countries.NameOf(Container.Origin), High(Form.Origin));
  StrPLCopy(Form.City, AnsiUpperCase(Container.City), High(Form.City));
  StrPLCopy(Form.Consignee, Container.Consignee, High(Form.Consignee));
end;

function LabelText(Container: TContainer; Countries: TCountries): string;
var
  Form: TLabelForm;
begin
  FillForm(Form, Container, Countries);
  Result := string(Form.Consignee) + #13#10 + string(Form.City) + #13#10 +
    string(Form.Number) + Format('  %d kg', [Form.Weight]) + #13#10 +
    'From ' + string(Form.Origin) + #13#10;
end;

end.
