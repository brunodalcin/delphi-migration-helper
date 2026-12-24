program PdfTool;
{ Drives the non-visual core of PowerPDF from the command line. pdf.py judges the output.

  PdfTool <out.pdf> <code page> <font> <width> <text> <title> <image name>
  The last three are UTF-16 in hexadecimal, so that the console code page plays no part. }
{$APPTYPE CONSOLE}
uses
  SysUtils, Classes, Windows, PdfTypes, PdfDoc, PdfFonts, PdfJpFonts, PdfGBFonts;

var
  CodePage: Integer;

function Decode(const Hex: string): string;
var
  Wide: WideString;
  I: Integer;
{$IFNDEF UNICODE}
  Size: Integer;
{$ENDIF}
begin
  SetLength(Wide, Length(Hex) div 4);
  for I := 1 to Length(Wide) do
    Wide[I] := WideChar(StrToInt('$' + Copy(Hex, I * 4 - 3, 4)));
{$IFDEF UNICODE}
  Result := Wide;
{$ELSE}
  { What an old program held in memory on a Windows with this code page. }
  Size := WideCharToMultiByte(CodePage, 0, PWideChar(Wide), Length(Wide), nil, 0, nil, nil);
  SetLength(Result, Size);
  WideCharToMultiByte(CodePage, 0, PWideChar(Wide), Length(Wide), PAnsiChar(Result), Size, nil, nil);
{$ENDIF}
end;

var
  Doc: TPdfDoc;
  Image: TPdfImage;
  Pixel: array[0..2] of Byte;
  Stream: TFileStream;
  Text, Name: string;
  I: Integer;
begin
  try
    CodePage := StrToInt(ParamStr(2));
{$IFNDEF UNICODE}
    case CodePage of
      932: LeadBytes := [#$81..#$9F, #$E0..#$FC];
      936: LeadBytes := [#$81..#$FE];
    end;
{$ENDIF}
    Text := Decode(ParamStr(5));
    Name := Decode(ParamStr(7));
    Doc := TPdfDoc.Create;
    Doc.UseOutlines := True;
    Doc.NewDoc;
    Doc.AddPage;
    Doc.Info.Title := Decode(ParamStr(6));
    Doc.OutlineRoot.AddChild.Title := Doc.Info.Title;
    Doc.Canvas.SetFont(ParamStr(3), 10);
    Doc.Canvas.TextOut(50, 700, Text);
    Doc.Canvas.TextRect(_PdfRect(50, 650, 550, 630), Text, paRightJustify, False);

    Image := TPdfImage.CreateStream(nil);
    Image.Attributes.AddItem('Type', TPdfName.CreateName('XObject'));
    Image.Attributes.AddItem('Subtype', TPdfName.CreateName('Image'));
    Image.Attributes.AddItem('Width', TPdfNumber.CreateNumber(1));
    Image.Attributes.AddItem('Height', TPdfNumber.CreateNumber(1));
    Image.Attributes.AddItem('ColorSpace', TPdfName.CreateName('DeviceRGB'));
    Image.Attributes.AddItem('BitsPerComponent', TPdfNumber.CreateNumber(8));
    FillChar(Pixel, SizeOf(Pixel), 200);
    Image.Stream.Write(Pixel, SizeOf(Pixel));
    Doc.AddXObject(Name, Image);
    Doc.Canvas.DrawXObject(50, 500, 20, 20, Name);

    Stream := TFileStream.Create(ParamStr(1), fmCreate);
    Doc.SaveToStream(Stream);
    Stream.Free;
    { Widths in thousandths of the font size, one per element of the string. }
    for I := 1 to Length(Text) do
      Write(Doc.Canvas.Attribute.Font.GetCharWidth(Text, I), ' ');
    Writeln;
    Writeln(Round(Doc.Canvas.TextWidth(Text) * 100));
    Writeln(Doc.Canvas.MeasureText(Text, StrToInt(ParamStr(4))));
    Doc.Free;
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      Halt(1);
    end;
  end;
end.
