unit FormPrinter;

interface

procedure OpenForm(const TemplateFile, DataFile: string);
procedure CloseForm;
procedure SetFormText(const Name, Value: string);
procedure SetFormNumber(const Name: string; Value: Double);
procedure SetFormDate(const Name: string; Value: TDateTime);
function FormPages: Integer;

{ The form as text: lines ended by CR LF, pages ended by a form feed }
function FormText: string;

{ Writes the commands for the matrix printer }
procedure PrintForm(const FileName: string);

implementation

uses SysUtils, Classes, RepTypes, RepData, RepTemplate, RepValues, RepExpr, RepPrinter, RepEngine;

var
  Data: TReportData;
  Template: TTemplate;
  Variables: TVariables;
  LastPages: Integer;

procedure CloseForm;
begin
  FreeAndNil(Data);
  FreeAndNil(Template);
  FreeAndNil(Variables);
  LastPages := 0;
end;

procedure OpenForm(const TemplateFile, DataFile: string);
var
  Lines: TStringList;
begin
  CloseForm;
  Data := TReportData.Create;
  Template := TTemplate.Create;
  Variables := TVariables.Create;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(TemplateFile);
    Template.Load(Lines.Text);
  finally
    Lines.Free;
  end;
  Data.LoadFromFile(DataFile);
end;

procedure NeedOpen;
begin
  if Data = nil then
    raise EReportError.Create('No form is open');
end;

procedure SetFormText(const Name, Value: string);
begin
  NeedOpen;
  Variables.SetValue(UpperCase(Name), Value);
end;

procedure SetFormNumber(const Name: string; Value: Double);
begin
  NeedOpen;
  Variables.SetValue(UpperCase(Name), Value);
end;

procedure SetFormDate(const Name: string; Value: TDateTime);
begin
  NeedOpen;
  Variables.SetValue(UpperCase(Name), Value);
end;

procedure RunForm(Output: TPageOutput);
var
  Engine: TReportEngine;
  Keep: IValueSource;
begin
  NeedOpen;
  Engine := TReportEngine.Create(Data, Template, Variables);
  Keep := Engine;     { frees the engine at the end }
  Engine.Run(Output);
  LastPages := Engine.PageNumber;
end;

function FormPages: Integer;
begin
  Result := LastPages;
end;

function FormText: string;
var
  Output: TTextOutput;
begin
  Output := TTextOutput.Create;
  try
    RunForm(Output);
    Result := Output.Text;
  finally
    Output.Free;
  end;
end;

procedure PrintForm(const FileName: string);
var
  Stream: TFileStream;
  Output: TMatrixOutput;
begin
  NeedOpen;
  Stream := TFileStream.Create(FileName, fmCreate);
  try
    Output := TMatrixOutput.Create(Stream, Template.PageRows);
    try
      RunForm(Output);
    finally
      Output.Free;
    end;
  finally
    Stream.Free;
  end;
end;

initialization

finalization
  CloseForm;

end.
