program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, MemberAccess;
const
  NewFile = '33353B4F74E176696F204E756E65733B323063373135396661643034613033646239626335376437' +
    '33313132616136353B303B0D0A3431373B416E6120436F6E636569E7E36F3B633735643336333964' +
    '64623066623137343264306638316263646665666238613B313B85949294F594811CF59AF5919C94' +
    'F5E4E5EEF594969086869AF515F5848094918794F543F581908681900D0A';
  OldFile = '31323B4A6FE36F205072EA6D696F3B30653135626637303066613738386630613765643738333534' +
    '313361373036313B303B9F9A90999D9AEFF590839C819487F590868114929C9AF5E60D0A39303B42' +
    '69613B66303637346365393961653933316265383633643265623262623639383035613B323BBBBA' +
    'A1B4F5A6BCB8A5B9B0A60D0A';
var
  Password, OldPassword, Note: string;
  Refused: Boolean;
begin
  Password := 'ma' + Txt([$E7, $E3]) + ' 5';
  OldPassword := Txt([$E9]) + ' segredo ' + Txt([$20AC]);
  Note := 'PAGA AT' + Txt([$C9]) + ' O DIA 10; ACESSO ' + Txt([$C0]) + ' QUADRA ' + Txt([$2013]) + ' TESTE';
  AddMember(417, 'Ana Concei' + Txt([$E7, $E3]) + 'o', Password, Note);
  AddMember(35, 'Ot' + Txt([$E1]) + 'vio Nunes', 'gol2004', '');
  Check(CanEnter(35, 'gol2004'), 'good password');
  Check(CanEnter(417, Password), 'good password with accents');
  Check(not CanEnter(417, 'maca 5'), 'wrong password');
  Check(MemberNote(417) = Note, 'note');
  SaveMembers('new.txt');
  Check(ReadHex('new.txt') = NewFile, 'bytes of the member file');
  LoadMembers('new.txt');
  Check(MemberNote(417) = Note, 'note after loading');
  Check(CanEnter(417, Password), 'good password after loading');
  WriteHex('old.txt', OldFile);
  LoadMembers('old.txt');
  Check(MemberCount = 2, 'members of the old version');
  Check(MemberName(12) = 'Jo' + Txt([$E3]) + 'o Pr' + Txt([$EA]) + 'mio', 'name of the old version');
  Check(MemberNote(12) = 'JOELHO: EVITAR EST' + Txt([$C1]) + 'GIO 3', 'note of the old version');
  Check(MemberNote(90) = 'nota simples', 'simple note of the old version');
  Check(CanEnter(12, OldPassword), 'password of the old version');
  Check(not CanEnter(90, 'abce'), 'third wrong password');
  Check(IsBlocked(90), 'blocked');
  Check(not CanEnter(90, 'abcd'), 'blocked member stays out');
  Unblock(90);
  Check(CanEnter(90, 'abcd'), 'unblocked member enters');
  ChangePassword(90, 'abcd', Password);
  Check(CanEnter(90, Password), 'new password');
  Refused := False;
  try
    ChangePassword(12, 'other', 'abcdef');
  except
    on Exception do
      Refused := True;
  end;
  Check(Refused, 'change with a wrong password');
  Writeln('PASS');
end.
