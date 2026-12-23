program AbTool;
{ Drives the non-visual core of Abbrevia from the command line. check.py judges the files. }
{$APPTYPE CONSOLE}
uses
  SysUtils, Classes, AbArcTyp, AbZipTyp, AbZipPrc, AbUnzPrc, AbGzTyp, AbTarTyp, AbDfDec;

type
  THelper = class
    procedure Insert(Sender: TObject; Item: TAbArchiveItem; OutStream: TStream);
    procedure InsertFromStream(Sender: TObject; Item: TAbArchiveItem; OutStream, InStream: TStream);
    procedure Extract(Sender: TObject; Item: TAbArchiveItem; const NewName: string);
    procedure ExtractToStream(Sender: TObject; Item: TAbArchiveItem; OutStream: TStream);
  end;

procedure THelper.Insert(Sender: TObject; Item: TAbArchiveItem; OutStream: TStream);
begin
  AbZip(TAbZipArchive(Sender), TAbZipItem(Item), OutStream);
end;

procedure THelper.InsertFromStream(Sender: TObject; Item: TAbArchiveItem;
  OutStream, InStream: TStream);
begin
  AbZipFromStream(TAbZipArchive(Sender), TAbZipItem(Item), OutStream, InStream);
end;

procedure THelper.Extract(Sender: TObject; Item: TAbArchiveItem; const NewName: string);
begin
  AbUnzip(Sender, TAbZipItem(Item), NewName);
end;

procedure THelper.ExtractToStream(Sender: TObject; Item: TAbArchiveItem; OutStream: TStream);
begin
  AbUnzipToStream(Sender, TAbZipItem(Item), OutStream);
end;

var
  Helper: THelper;

function OpenZip(const Name: string; Mode: Word): TAbZipArchive;
begin
  Result := TAbZipArchive.Create(Name, Mode);
  Result.InsertHelper := Helper.Insert;
  Result.InsertFromStreamHelper := Helper.InsertFromStream;
  Result.ExtractHelper := Helper.Extract;
  Result.ExtractToStreamHelper := Helper.ExtractToStream;
  if ParamCount >= 4 then
    Result.Password := AnsiString(ParamStr(4));
end;

function OpenOther(const Name: string; Mode: Word): TAbArchive;
begin
  if LowerCase(ExtractFileExt(Name)) = '.tar' then
    Result := TAbTarArchive.Create(Name, Mode)
  else
    Result := TAbGzipArchive.Create(Name, Mode);
end;

{ AbTool <command> <archive or input> <folder or output> [password or comment] }
var
  Archive: TAbArchive;
  Source, Target: TFileStream;
  Command: string;
  I: Integer;
begin
  Helper := THelper.Create;
  try
    Command := ParamStr(1);
    if (Command = 'deflate') or (Command = 'inflate') then
    begin
      Source := TFileStream.Create(ParamStr(2), fmOpenRead);
      Target := TFileStream.Create(ParamStr(3), fmCreate);
      if Command = 'deflate' then
        DeflateStream(Source, Target)
      else
        Inflate(Source, Target, nil);
      Target.Free;
      Source.Free;
      Exit;
    end;
    if Command = 'comment' then
    begin
      Archive := OpenZip(ParamStr(2), fmOpenReadWrite);
      Archive.Load;
      TAbZipArchive(Archive).ZipfileComment := AnsiString(ParamStr(3));
      Archive.Save;
      Archive.Free;
      Exit;
    end;
    if (Command = 'zip') or (Command = 'tar') then
    begin
      if Command = 'zip' then
        Archive := OpenZip(ParamStr(2), fmCreate)
      else
        Archive := OpenOther(ParamStr(2), fmCreate);
      Archive.Load;
      Archive.BaseDirectory := ParamStr(3);
      Archive.AddFiles('*', 0);
      Archive.Save;
      Archive.Free;
      Exit;
    end;
    if Command = 'unzip' then
      Archive := OpenZip(ParamStr(2), fmOpenRead)
    else
      Archive := OpenOther(ParamStr(2), fmOpenRead);
    Archive.Load;
    Archive.BaseDirectory := ParamStr(3);
    for I := 0 to Archive.Count - 1 do
    begin
      Target := TFileStream.Create(IncludeTrailingPathDelimiter(ParamStr(3)) + IntToStr(I),
        fmCreate);
      Archive.ExtractToStream(Archive.ItemList[I].FileName, Target);
      Target.Free;
      Writeln(Archive.ItemList[I].FileName);
    end;
    Archive.Free;
  except
    on E: Exception do
    begin
      Writeln('ERROR ', E.ClassName, ': ', E.Message);
      Halt(1);
    end;
  end;
end.
