unit UDMRecursos;

interface

uses
  System.SysUtils,
  System.Classes,
  System.ImageList,
  System.Notification,
  System.IOUtils,

  Winapi.Windows,
  Vcl.Forms,
  Vcl.ExtCtrls,
  Vcl.ImgList,
  Vcl.Controls,

  cxGraphics,
  cxImageList,

  Interacao.Versao,
  Interacao.PersonalizaEmpresa,
  Interacao.Licenca,
  Model.Entidade.ConfiguracaoINI,

  {$IFNDEF PRINTER_CUPOM}
  View.Abertura,
  View.Login,
  {$ENDIF}

  FuncoesFormulario,
  UConstantesDGE,
  UBaseObject,
  View.WaitAMoment;

type
  TLoteProduto = class(TBaseObject)
    private
      aCodigo : Integer;
      aDescricao : String;
      aFabricacao,
      aValidade  : TDateTime;
      procedure SetID(const Value: String);
      function GetID: String;
    public
      property Codigo : Integer read aCodigo write aCodigo;
      property ID : String read GetID write SetID;
      property Descricao  : String read aDescricao write aDescricao;
      property Fabricacao : TDateTime read aFabricacao write aFabricacao;
      property Validade   : TDateTime read aValidade write aValidade;

      constructor Create;
  end;

  TDMRecursos = class(TDataModule)
    ImgPrincipalEnabled: TcxImageList;
    ImgPrincipalDisabled: TcxImageList;
    ImgPrincipalHot: TcxImageList;
    ImgPrincipal16x16: TcxImageList;
    ImgBotoesEnabled: TcxImageList;
    ImgBotoesDisabled: TcxImageList;
    ImgBotoesHot: TcxImageList;
    ImgBotoes16x16: TcxImageList;
    ncNotificationCenter: TNotificationCenter;
    procedure DataModuleCreate(Sender: TObject);
  private
    { Private declarations }
    procedure HandleErrors(Sender: TObject; E : Exception);
  public
    { Public declarations }
  end;

var
  DMRecursos: TDMRecursos;

  ViewWaitAMoment: TViewWaitAMoment;
  FormFunction   : TFormularios;
  gSistema       : TSistema;
  gConfiguracoes : IConfiguracaoIni;
  gVersaoApp     : IVersao;
  gPersonalizaEmpresa : IPersonalizaEmpresa;
  gLicencaSistema : ILicenca;
  gReformaTributaria : Boolean;

  procedure WaitAMomentFree;
  procedure WaitAMoment(const aTag : Integer = -1; const aMensabem : String = '');
  procedure InstalarFonteWindows(aFontName, aFontDescription : String);
  procedure NotificarUsuario(aNotificacao : TNotification);

  function NotificationCenter : TNotificationCenter;

  {$IFNDEF PRINTER_CUPOM}
  procedure SplashFree;
  procedure SplashShow(const Aonwer : TComponent);
  procedure SplashMessage(pMessage : String);

  function ExecutarLogin() : Boolean;
  {$ENDIF}
  procedure ExcluirArquivosAlertaSistema;
  procedure TempoInicializacao(const aEtapa : String; const aFinalizar : Boolean = False);

implementation

{$R *.dfm}

uses
  System.Diagnostics,
  Service.Message,
  Controller.Factory;

var
  gTempoInicializacao  : TStopwatch;
  gTempoUltimaEtapa    : Int64;
  gTempoInicializacaoEncerrado : Boolean;

procedure WaitAMomentFree;
begin
  if Assigned(ViewWaitAMoment) then
  begin
    ViewWaitAMoment.HideView;
    FreeAndNil(ViewWaitAMoment);
  end;

  Application.BringToFront; // Trazer aplicação para frente
end;

procedure WaitAMoment(const aTag : Integer = -1; const aMensabem : String = '');
begin
  if not Assigned(ViewWaitAMoment) then
    ViewWaitAMoment := TViewWaitAMoment.Create(Application);

  ViewWaitAMoment
    .Tipo(aTag)
    .Mensagem(aMensabem)
    .ShowView;
end;

procedure InstalarFonteWindows(aFontName, aFontDescription : String);
var
  aExiste : Boolean;
  aFileName : String;
begin
  aExiste   := (Screen.Fonts.IndexOf(Trim(aFontName)) > 0) or (Screen.Fonts.IndexOf(Trim(aFontDescription)) > 0);
  aFileName := ExtractFilePath(ParamStr(0)) + aFontName;
  if (not aExiste) and FileExists(aFileName) then
    AddFontResource(PChar(aFileName));
end;

procedure NotificarUsuario(aNotificacao : TNotification);
begin
  if Assigned(aNotificacao) then
    NotificationCenter.PresentNotification(aNotificacao);
end;

function NotificationCenter : TNotificationCenter;
begin
  Result := DMRecursos.ncNotificationCenter;
end;

{$IFNDEF PRINTER_CUPOM}
procedure SplashFree;
begin
  try
    try
      if (FrmAbertura <> nil) then
        FrmAbertura.Close;
    except
    end
  finally
  end
end;

(*
  IMR - 11/12/2026 :
    Removida a pausa fixa "Sleep(500)" após exibir o splash. O "FrmAbertura.Update"
    no bloco "finally" já garante que a tela seja pintada antes de continuar.
    Inserido o registro do tempo de criação e de exibição do splash
    ("TempoInicializacao").
*)
{*
procedure SplashShow(const Aonwer : TComponent);
begin
  try
    try
      if (FrmAbertura = nil) then
      begin
        FrmAbertura := TFrmAbertura.Create(Aonwer);
        FrmAbertura.Show;

        Sleep(500);
      end;
    except
    end
  finally
    try
      FrmAbertura.Update;
    except
    end
  end
end;
*}
procedure SplashShow(const Aonwer : TComponent);
begin
  try
    try
      if (FrmAbertura = nil) then
      begin
        FrmAbertura := TFrmAbertura.Create(Aonwer);
        TempoInicializacao('Splash: TFrmAbertura criado');

        FrmAbertura.Show;
        TempoInicializacao('Splash: Show');
      end;
    except
    end
  finally
    try
      FrmAbertura.Update;
    except
    end
  end
end;

procedure SplashMessage(pMessage : String);
begin
  try
    try
      if (FrmAbertura <> nil) then
          FrmAbertura.SetMensagem( Trim(pMessage) );
    except
    end
  finally
  end
end;

(*
  IMR - 11/12/2026 :
    Registro do tempo de criação da tela de login (ver "TempoInicializacao").
    O registro não é mais encerrado aqui: no SGE ele é encerrado no .dpr, após a
    criação da tela principal, para medir também o que ocorre depois do login.
*)
function ExecutarLogin() : Boolean;
var
  aRetorno : Boolean;
begin
  aRetorno := False;
  try
    FrmLogin := TFrmLogin.Create(Application);
    TempoInicializacao('Tela de login criada');
    aRetorno := (FrmLogin.ShowModal = mrOK);
  finally
    Result := aRetorno;
  end;
end;

{$ENDIF}

(*
  IMR - 11/12/2026 :
    Registro do tempo de cada etapa da inicialização do sistema, até a criação
    da tela de login, para identificar o que atrasa a abertura.
    - A primeira chamada inicia a contagem.
    - Cada chamada grava uma linha com o tempo da etapa (desde a chamada
      anterior) e o tempo total, em "_log\inicializacao_AAAA-MM.log" na pasta
      do executável.
    - "aFinalizar = True" encerra o registro: chamadas posteriores (ex.: troca
      de usuário) são ignoradas.
    - Qualquer falha de gravação é ignorada, para nunca impedir a abertura.
*)
procedure TempoInicializacao(const aEtapa : String; const aFinalizar : Boolean = False);
var
  aTotal   ,
  aParcial : Int64;
  aPasta   ,
  aNomeArquivo ,
  aLinha   : String;
  aArquivo : TextFile;
begin
  if gTempoInicializacaoEncerrado then
    Exit;

  try
    if not gTempoInicializacao.IsRunning then
    begin
      gTempoInicializacao := TStopwatch.StartNew;
      gTempoUltimaEtapa   := 0;
    end;

    aTotal   := gTempoInicializacao.ElapsedMilliseconds;
    aParcial := aTotal - gTempoUltimaEtapa;
    gTempoUltimaEtapa := aTotal;

    aLinha := Format('%s | %s | %-35s | %7d ms | total %7d ms', [
      FormatDateTime('yyyy-mm-dd hh:nn:ss.zzz', Now),
      ExtractFileName(ParamStr(0)),
      aEtapa,
      aParcial,
      aTotal]);

    aPasta := ExtractFilePath(ParamStr(0)) + '_log\';
    ForceDirectories(aPasta);
    aNomeArquivo := aPasta + 'inicializacao_' + FormatDateTime('yyyy-mm', Date) + '.log';

    AssignFile(aArquivo, aNomeArquivo);
    if FileExists(aNomeArquivo) then
      Append(aArquivo)
    else
      Rewrite(aArquivo);

    try
      WriteLn(aArquivo, aLinha);
    finally
      CloseFile(aArquivo);
    end;
  except
    // O registro de tempo nunca deve impedir a abertura do sistema
  end;

  if aFinalizar then
    gTempoInicializacaoEncerrado := True;
end;

procedure ExcluirArquivosAlertaSistema;
var
  tipoAlerta  : TTipoAlertaSistema;
  aFileAlerta : String;
begin
  for tipoAlerta := Low(SYS_ALERTA_ARQUIVOS) to High(SYS_ALERTA_ARQUIVOS) do
  begin
    aFileAlerta := ExtractFilePath(ParamStr(0)) + SYS_ALERTA_ARQUIVOS[tipoAlerta];
    if FileExists(aFileAlerta) then
      System.SysUtils.DeleteFile(aFileAlerta);
  end;
end;

{ TLoteProduto }

constructor TLoteProduto.Create;
begin
  inherited Create;
  aDescricao  := EmptyStr;
  aFabricacao := StrToDate(SYS_EMPTY_DATE);
  aValidade   := StrToDate(SYS_EMPTY_DATE);
end;

function TLoteProduto.GetID: String;
begin
  Result := IDGuid;
end;

procedure TLoteProduto.SetID(const Value: String);
begin
  IDGuid := Trim(Value);
end;

{ TDMRecursos }

procedure TDMRecursos.DataModuleCreate(Sender: TObject);
begin
  InstalarFonteWindows(SYS_BAUHS93, SYS_BAUHS93_DESCRIPTION);
//  Application.OnException := HandleErrors;
end;

procedure TDMRecursos.HandleErrors(Sender: TObject; E: Exception);
begin
//  TServiceMessage.ShowError(E.Message);
end;

initialization
  gConfiguracoes := TConfiguracaoIni.New(TPath.Combine(ExtractFilePath(ParamStr(0)), FILE_SETTINGS_INI)).Load;
  gVersaoApp     := TFactoryController.getInstance().getVersaoController();
  gPersonalizaEmpresa := TFactoryController.getInstance().getPersonalizaEmpresa();
  gLicencaSistema := TFactoryController.getInstance().getLicenca();
  FormFunction    := TFormularios.Create;

finalization
  FormFunction.Destroy;

end.
