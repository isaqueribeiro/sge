unit View.AutoUpgrade;

interface

uses
  Winapi.ShellAPI,
  // IMR - 11/12/2026 : Download pelo THTTPClient (HTTPS nativo do Windows), no lugar do TACBrDownload
  System.Net.HttpClient,
  System.Net.URLClient,

  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, System.IOUtils,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, // auHTTP, auAutoUpgrader,
  Vcl.ComCtrls, Vcl.StdCtrls, Vcl.ExtCtrls, dxGDIPlusClasses;

type
  TFrmAutoUpgrade = class(TForm)
    Label1: TLabel;
    lblProgresso: TLabel;
    Label4: TLabel;
    Label6: TLabel;
    lblURLApp: TLabel;
    lblURLInfo: TLabel;
    btnVerificarUpgrade: TButton;
    prgBrAtualizacao: TProgressBar;
    imgUpgrade: TImage;
    procedure btnVerificarUpgradeClick(Sender: TObject);
    procedure AutoUpgraderProProgress(Sender: TObject; const FileURL: string;
      FileSize, BytesRead, ElapsedTime, EstimatedTimeLeft: Integer;
      PercentsDone, TotalPercentsDone: Byte; TransferRate: Single);
    procedure FormCreate(Sender: TObject);
    procedure AutoUpgraderProAborted(Sender: TObject);
    procedure AutoUpgraderProNoUpdateAvailable(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure AutoUpgraderProFileDone(Sender: TObject; const FileName: string);
    procedure FormShow(Sender: TObject);
    procedure AutoUpgraderProEndUpgrade(Sender: TObject; var RestartImediately: Boolean);
    procedure lblURLInfoClick(Sender: TObject);
    procedure lblURLAppClick(Sender: TObject);
  private
    { Private declarations }
    aFileInfoVersion : TFileName;
    ArquivosBaixados : TStringList;
    FErroDownload    : String;
    procedure LabelTransparente;
    procedure GerarUpgrade;

    procedure ReceberDados(const Sender: TObject; AContentLength: Int64; AReadCount: Int64; var AAbort: Boolean);
    procedure ExecutarAtualizador;
    function BaixarHTTP(const aUrl, aArquivo : String) : Boolean;
    function BaixarInfo : Boolean;
    procedure BaixarArquivo(const aUrl, aFileName : String);
    procedure BaixarAtualizacao;

    function ObterVersaoHTTP : String;
    function ObterMessageHTTP : String;
    function ObterIdVersaoHTTP(const sVersao : String) : Currency;
  public
    { Public declarations }
  end;

var
  FrmAutoUpgrade : TFrmAutoUpgrade;

const
  UPGRADE_AGIL = 'UpgradeAgil.exe';

  procedure AtivarUpgradeAutomatico;
  procedure ExcluirArquivosTemporarios;

implementation

{$R *.dfm}

uses
//  auUtils,
  System.Threading, // IMR - 16/12/2026 : TTask (verificação automática em segundo plano)
  System.SyncObjs,  // IMR - 16/12/2026 : TInterlocked (uma verificação por vez)
  UFuncoes,
  UConstantesDGE,
  UDMBusiness,
  uDMRecursos;

var
  FVerificandoUpgrade : Integer = 0; // IMR - 16/12/2026 : 1 enquanto uma verificação automática está em andamento

{*
procedure AtivarUpgradeAutomatico;
begin
  if FormFunction.EstaAberto('FrmAutoUpgrade') or Assigned(FrmAutoUpgrade) then
    Exit;

  try
    try

      FrmAutoUpgrade := TFrmAutoUpgrade.Create(Application);

      with FrmAutoUpgrade do
      begin
        // IMR - 11/12/2026 : Sem o arquivo de versão do servidor não há o que comparar
        if BaixarInfo then
          if gVersaoApp.VersionID < ObterIdVersaoHTTP(ObterVersaoHTTP) then
            if ShowConfirmation(Caption, ObterMessageHTTP + #13#13 + 'Deseja atualizar agora o sistema?') then
              BaixarAtualizacao;
      end;

    except
    end;
  finally
    if Assigned(FrmAutoUpgrade) then
      FrmAutoUpgrade.Free;
  end;
end;
*}

procedure VerificarUpgradeAutomatico;
(*
  IMR - 16/12/2026 :
    Executada fora da thread principal (ver AtivarUpgradeAutomatico). Os downloads (arquivo de versão
    e atualizador) ficam nesta thread; a criação/liberação da tela, a confirmação, os avisos e a
    execução do atualizador vão para a thread principal (TThread.Synchronize), porque a VCL não é
    thread-safe. A tela é criada sem dono (nil) e não é exibida: serve apenas para os métodos de
    download e leitura do arquivo de versão.
*)
var
  aForm       : TFrmAutoUpgrade;
  aAberta     ,
  aAtualizar  ,
  aBaixado    : Boolean;
  aAtualizador: String;
begin
  aForm      := nil;
  aAberta    := False;
  aAtualizar := False;
  try
    try
      TThread.Synchronize(nil, procedure
      begin
        // A tela de atualização aberta pelo usuário já faz a verificação
        aAberta := FormFunction.EstaAberto('FrmAutoUpgrade');
        if not aAberta then
          aForm := TFrmAutoUpgrade.Create(nil);
      end);

      if aAberta or (not Assigned(aForm)) then
        Exit;

      // Sem o arquivo de versão do servidor não há o que comparar
      if aForm.BaixarInfo then
        if gVersaoApp.VersionID < aForm.ObterIdVersaoHTTP(aForm.ObterVersaoHTTP) then
          TThread.Synchronize(nil, procedure
          begin
            aAtualizar := ShowConfirmation(aForm.Caption, aForm.ObterMessageHTTP + #13#13 + 'Deseja atualizar agora o sistema?');
          end);

      if aAtualizar then
      begin
        aAtualizador := ExtractFilePath(ParamStr(0)) + UPGRADE_AGIL;
        aBaixado     := aForm.BaixarHTTP('https://' + DOWNLOAD_URL_GESTAO_AGIL_UPGRADE + 'AtualizarSistemasAgil.exe', aAtualizador);

        TThread.Synchronize(nil, procedure
        begin
          if aBaixado then
            aForm.ExecutarAtualizador
          else
            ShowWarning(aForm.Caption, 'Não foi possível baixar o atualizador do sistema.' + #13#13 + aForm.FErroDownload);
        end);
      end;
    except
    end;
  finally
    if Assigned(aForm) then
      TThread.Synchronize(nil, procedure
      begin
        aForm.Free;
      end);

    TInterlocked.Exchange(FVerificandoUpgrade, 0);
  end;
end;

procedure AtivarUpgradeAutomatico;
(*
  IMR - 16/12/2026 :
    - Antes a rotina criava a tela e mostrava a confirmação na thread do TTask (AutoUpdateSystem, no
      UPrinc do SGE e do SGI), e a VCL não é thread-safe. Agora a verificação é feita por
      VerificarUpgradeAutomatico, que leva à thread principal tudo o que é de tela;
    - Chamada na thread principal (tmrAutoUpgrade, a cada 15 minutos), a verificação passa para um
      TTask: com o servidor fora do ar a tela não fica mais parada até o tempo limite da conexão;
    - A variável global FrmAutoUpgrade era liberada sem voltar a nil, então "Assigned(FrmAutoUpgrade)"
      ficava verdadeiro depois da primeira verificação e as seguintes (timer) não aconteciam. O
      controle de uma verificação por vez passa a ser FVerificandoUpgrade.
*)
begin
  if (TInterlocked.CompareExchange(FVerificandoUpgrade, 1, 0) <> 0) then
    Exit;

  if (TThread.CurrentThread.ThreadID = MainThreadID) then
    TTask.Run(VerificarUpgradeAutomatico)
  else
    VerificarUpgradeAutomatico;
end;

procedure ExcluirArquivosTemporarios;
var
  I : Integer;
  aFiles : TStringList;
begin
  aFiles := TStringList.Create;
  try
    aFiles.Clear;
    aFiles.BeginUpdate;
    aFiles.Add('SGE.exe.part');
    aFiles.Add('SGI.exe.part');
    aFiles.Add('SGO.exe.part');
    aFiles.Add('VersaoHTTP_SGE.inf.part');
    aFiles.Add('VersaoHTTP_SGI.inf.part');
    aFiles.Add('VersaoHTTP_SGO.inf.part');
    aFiles.Add('PrinterCupom.exe.part');
    aFiles.Add(UPGRADE_AGIL + '.part');
    aFiles.Add('cce_informe.rtf.part');
    aFiles.EndUpdate;

    for I := 0 to Pred(aFiles.Count) do
      if FileExists( TPath.Combine(ExtractFilePath(ParamStr(0)), aFiles.Strings[I]) ) then
        DeleteFile( TPath.Combine(ExtractFilePath(ParamStr(0)), aFiles.Strings[I]) );
  finally
    aFiles.Free;
  end;
end;

procedure TFrmAutoUpgrade.GerarUpgrade;
var
  aFileTMP ,
  aFileNEW ,
  aFileOLD ,
  sCommand : String;
  aCommand : TStringList;
  I : Integer;
begin
  if Assigned(ArquivosBaixados) then
    if (ArquivosBaixados.Count > 0) then
    begin
      sCommand := ExtractFilePath(ParamStr(0)) + 'Upgrades.bat';
      aCommand := TStringList.Create;
      try
        aCommand.Add('pause');              // PROVISÓRIO
        aCommand.Add('attrib /s /d -s -h'); // Desocultar arquivos

        for I := ArquivosBaixados.Count - 1 DownTo 0 do
        begin
          aFileTMP := ExtractFileName(ArquivosBaixados.Strings[I]);
          aFileNEW := StringReplace(aFileTMP, '.uTMP', '', [rfReplaceAll]);
          aFileOLD := aFileNEW + '.old';

          if FileExists(aFileOLD) then aCommand.Add('del ' + aFileOLD + ' /s');             // Deletar arquivo antigo
          if FileExists(aFileNEW) then aCommand.Add('rename ' + aFileNEW + ' ' + aFileOLD); // Renomear arquivo atual para guardá-lo
          if FileExists(aFileTMP) then aCommand.Add('rename ' + aFileTMP + ' ' + aFileNEW); // Renomear novo arquivo para disponibilizá-lo
        end;

        aCommand.Add('pause');              // PROVISÓRIO
        aCommand.SaveToFile(sCommand);
      finally
        aCommand.Free;
      end;
    end;
end;

procedure TFrmAutoUpgrade.AutoUpgraderProAborted(Sender: TObject);
begin
  lblProgresso.Caption      := 'Atualização abortada!';
  prgBrAtualizacao.Position := 0;
end;

procedure TFrmAutoUpgrade.AutoUpgraderProEndUpgrade(Sender: TObject; var RestartImediately: Boolean);
begin
  ; //Self.GerarUpgrade;
end;

procedure TFrmAutoUpgrade.AutoUpgraderProFileDone(Sender: TObject;
  const FileName: string);
var
  sFileName : String;
begin
  // Artifício para baixar arquivos de extensão *._DLL, pois determinados
  // servidores Web impedem a publicação de arquivos *.dll.
  // Observação: A extensão "uTMP" pertence ao algorítimo de download dos arquivos.
  if ( Pos('._dll.uTMP', FileName) > 0 ) then
  begin
    sFileName := StringReplace(FileName, '._dll.uTMP', '.dll.uTMP', []);
    RenameFile(FileName, sFileName);
    ArquivosBaixados.Add(sFileName);
  end
  else
    ArquivosBaixados.Add(FileName);

  // Instalar fontes no Windows
  if ( Pos('.TTF.uTMP', FileName) > 0 ) then
    InstalarFonteWindows(SYS_BAUHS93, SYS_BAUHS93_DESCRIPTION);
end;

procedure TFrmAutoUpgrade.AutoUpgraderProNoUpdateAvailable(Sender: TObject);
begin
  lblProgresso.Caption := 'Sem atualização!';
end;

procedure TFrmAutoUpgrade.AutoUpgraderProProgress(Sender: TObject;
  const FileURL: string; FileSize, BytesRead, ElapsedTime,
  EstimatedTimeLeft: Integer; PercentsDone, TotalPercentsDone: Byte;
  TransferRate: Single);
begin
  lblProgresso.Caption      := 'Baixando de ' + QuotedStr(FileURL) + '...';
  prgBrAtualizacao.Position := PercentsDone;
end;

{*
procedure TFrmAutoUpgrade.BaixarArquivo(const aUrl, aFileName: String);
begin
  ACBrDownload.DownloadUrl     := aUrl;
  ACBrDownload.DownloadNomeArq := aFileName + '_v' + ObterVersaoHTTP + Copy(aUrl, Length(aUrl) - 3, 4);
  ACBrDownload.DownloadDest    := '.\';

  DeleteFile('.\' + ACBrDownload.DownloadNomeArq);
  DeleteFile('.\' + ACBrDownload.DownloadNomeArq + '.part');

  ACBrDownload.StartDownload;
end;

procedure TFrmAutoUpgrade.BaixarInfo;
begin
  ACBrDownload.DownloadUrl     := lblURLInfo.Caption;
  ACBrDownload.DownloadNomeArq := 'VersaoHTTP_' + gPersonalizaEmpresa.InternalName + '.inf';
  ACBrDownload.DownloadDest    := '.\';
  ACBrDownload.StartDownload;

  aFileInfoVersion := ExtractFilePath(ParamStr(0)) + ACBrDownload.DownloadNomeArq;
end;

procedure TFrmAutoUpgrade.BaixarAtualizacao;
begin
(*
  IMR - 11/12/2026 :
    Servidor de atualização alterado para gestaoagil.online, acessado por HTTPS.
*)
  //ACBrDownload.DownloadUrl     := 'http://' + DOWNLOAD_URL_AGIL_SOFTWARES_UPGRADE + 'AtualizarSistemasAgil.exe';
  //ACBrDownload.DownloadUrl     := 'http://' + DOWNLOAD_URL_GERASYS_TI_DRH_UPGRADE + 'AtualizarSistemasAgil.exe';
  ACBrDownload.DownloadUrl     := 'https://' + DOWNLOAD_URL_GESTAO_AGIL_UPGRADE + 'AtualizarSistemasAgil.exe';
  ACBrDownload.DownloadNomeArq := UPGRADE_AGIL;
  ACBrDownload.DownloadDest    := '.\';

  DeleteFile('.\' + ACBrDownload.DownloadNomeArq);
  DeleteFile('.\' + ACBrDownload.DownloadNomeArq + '.part');

  ACBrDownload.StartDownload;
end;
*}

procedure TFrmAutoUpgrade.BaixarArquivo(const aUrl, aFileName: String);
(*
  IMR - 11/12/2026 :
    Download pelo THTTPClient (BaixarHTTP), gravado na pasta do executável.
*)
var
  aArquivo : String;
begin
  aArquivo := ExtractFilePath(ParamStr(0)) + aFileName + '_v' + ObterVersaoHTTP + Copy(aUrl, Length(aUrl) - 3, 4);

  if not BaixarHTTP(aUrl, aArquivo) then
    ShowWarning(Self.Caption, 'Não foi possível baixar o arquivo.' + #13#13 + FErroDownload);
end;

function TFrmAutoUpgrade.BaixarInfo : Boolean;
(*
  IMR - 11/12/2026 :
    Download pelo THTTPClient (BaixarHTTP), gravado na pasta do executável. Retorna False quando o
    arquivo de versão não pôde ser baixado; nesse caso a cópia local antiga é excluída, para que não
    seja usada na comparação de versões.
*)
begin
  aFileInfoVersion := ExtractFilePath(ParamStr(0)) + 'VersaoHTTP_' + gPersonalizaEmpresa.InternalName + '.inf';

  Result := BaixarHTTP(lblURLInfo.Caption, aFileInfoVersion);

  if (not Result) and FileExists(aFileInfoVersion) then
    DeleteFile(aFileInfoVersion);
end;

procedure TFrmAutoUpgrade.BaixarAtualizacao;
(*
  IMR - 11/12/2026 :
    Servidor de atualização alterado para gestaoagil.online, acessado por HTTPS.
    Download pelo THTTPClient (BaixarHTTP); o atualizador só é executado se o download for concluído.
*)
begin
  if BaixarHTTP('https://' + DOWNLOAD_URL_GESTAO_AGIL_UPGRADE + 'AtualizarSistemasAgil.exe', ExtractFilePath(ParamStr(0)) + UPGRADE_AGIL) then
    ExecutarAtualizador
  else
    ShowWarning(Self.Caption, 'Não foi possível baixar o atualizador do sistema.' + #13#13 + FErroDownload);
end;

procedure TFrmAutoUpgrade.btnVerificarUpgradeClick(Sender: TObject);
begin
  // IMR - 11/12/2026 : Informar a falha em vez de concluir que não há versão nova
  if not BaixarInfo then
    ShowWarning(Self.Caption, 'Não foi possível verificar se há atualização disponível.' + #13#13 + FErroDownload)
  else
  if gVersaoApp.VersionID >= ObterIdVersaoHTTP(ObterVersaoHTTP) then
  begin
    lblProgresso.Caption := 'Nenhuma versão nova disponível!';
    ShowInformation(Self.Caption, 'Nenhuma versão nova disponível!' + #13 + 'Você está com a versão mais atual do sistema.');
  end
  else
  if ShowConfirmation(Self.Caption, ObterMessageHTTP + #13#13 + 'Deseja atualizar agora o sistema?') then
    BaixarAtualizacao;

//  lblProgresso.Caption := 'Verificando atualização...';
//  AutoUpgraderPro.CheckUpdate;
end;

procedure TFrmAutoUpgrade.FormClose(Sender: TObject; var Action: TCloseAction);
begin
//  AutoUpgraderPro.AutoCheck := False;
  Action := caFree;
end;

procedure TFrmAutoUpgrade.FormCreate(Sender: TObject);
var
  sAppName : String;
const
//  URL_EXE = 'http://' + DOWNLOAD_URL_AGIL_SOFTWARES_UPGRADE + '%s.exe';
//  URL_INF = 'http://' + DOWNLOAD_URL_AGIL_SOFTWARES_UPGRADE + '%s_Upgrade.inf';
//  URL_EXE = 'http://' + DOWNLOAD_URL_HOME_AUTOMACAO_UPGRADE + '%s.exe';
//  URL_INF = 'http://' + DOWNLOAD_URL_HOME_AUTOMACAO_UPGRADE + '%s_Upgrade.inf';
//  URL_EXE = 'http://' + DOWNLOAD_URL_GERASYS_TI_DRH_UPGRADE + '%s.exe';
//  URL_INF = 'http://' + DOWNLOAD_URL_GERASYS_TI_DRH_UPGRADE + '%s_Upgrade.inf';
  URL_EXE = 'https://' + DOWNLOAD_URL_GESTAO_AGIL_UPGRADE + '%s.exe';
  URL_INF = 'https://' + DOWNLOAD_URL_GESTAO_AGIL_UPGRADE + '%s_Upgrade.inf';
begin
(*
  IMR - 11/12/2026 :
    Servidor de atualização alterado para gestaoagil.online, acessado por HTTPS.
*)
  sAppName := gPersonalizaEmpresa.InternalName;

  lblURLApp.Caption  := Format(URL_EXE, [sAppName]);
  lblURLApp.Hint     := sAppName;
  lblURLInfo.Caption := Format(URL_INF, [sAppName]);
  aFileInfoVersion   := EmptyStr;

//  AutoUpgraderPro.InfoFileURL   := lblURLInfo.Caption;
//  AutoUpgraderPro.VersionNumber := GetFileVersion;
//  AutoUpgraderPro.VersionDate   := GetReleaseDate;

  ArquivosBaixados := TStringList.Create;
  ArquivosBaixados.Clear;

  ReportMemoryLeaksOnShutdown := False; // Não notificar vazamento de memória
end;

procedure TFrmAutoUpgrade.FormShow(Sender: TObject);
begin
  LabelTransparente;
end;

procedure TFrmAutoUpgrade.LabelTransparente;
var
  I : Integer;
begin
  for I := 0 to Self.ComponentCount - 1 do
    if (Components[I] is TLabel) then
    begin
      TLabel(Components[I]).Transparent := False;
      TLabel(Components[I]).Transparent := True;
    end;
end;

procedure TFrmAutoUpgrade.lblURLAppClick(Sender: TObject);
begin
  // IMR - 11/12/2026 : BaixarInfo passou a indicar falha no download
  if BaixarInfo then
    BaixarArquivo(TLabel(Sender).Caption, TLabel(Sender).Hint)
  else
    ShowWarning(Self.Caption, 'Não foi possível obter a versão disponível.' + #13#13 + FErroDownload);
end;

procedure TFrmAutoUpgrade.lblURLInfoClick(Sender: TObject);
begin
//  OpenURL(TLabel(Sender).Caption, True);
end;

function TFrmAutoUpgrade.ObterIdVersaoHTTP(const sVersao: String): Currency;
var
  I : Integer;
  sVersaoID : String;
  aVersao   : TArray<String>;
  aRetorno  : Currency;
begin
  aVersao   := sVersao.Split(['.'], 4);
  sVersaoID := EmptyStr;

  for I := Low(aVersao) to High(aVersao) do
    sVersaoID := sVersaoID + FormatFloat('00', StrToIntDef(aVersao[I], 0));

  Result := StrToCurrDef(sVersaoID, 0);
end;

function TFrmAutoUpgrade.ObterMessageHTTP: String;
var
  aRetorno : String;
  aInfo : TStringList;
  I : Integer;
  aLer : Boolean;
begin
  aRetorno := EmptyStr;

  if FileExists(aFileInfoVersion) then
  begin
    aInfo := TStringList.Create;
    aLer  := False;
    try
      aInfo.LoadFromFile(aFileInfoVersion);
      for I := 0 to aInfo.Count - 1 do
      begin
        if not aLer then
          aLer := (Pos('#message=', aInfo.Strings[I]) > 0);

        if aLer then
        begin
          if (aRetorno = EmptyStr) then
            aRetorno := 'Versão ' + ObterVersaoHTTP + #13 + aInfo.Strings[I] + #13
          else
            aRetorno := aRetorno + #13 + aInfo.Strings[I];

          if (Pos('}', aInfo.Strings[I]) > 0) then
            aLer := False;
        end;
      end;

      aRetorno := StringReplace(aRetorno, '#message={', '', [rfReplaceAll]);
      aRetorno := StringReplace(aRetorno, '}', '', [rfReplaceAll]);

    finally
      aInfo.Free;
    end;
  end;

  Result := aRetorno;
end;

function TFrmAutoUpgrade.ObterVersaoHTTP : String;
var
  aRetorno : String;
  aInfo : TStringList;
  I : Integer;
begin
  aRetorno := EmptyStr;

  if FileExists(aFileInfoVersion) then
  begin
    aInfo := TStringList.Create;
    try
      aInfo.LoadFromFile(aFileInfoVersion);
      for I := 0 to aInfo.Count - 1 do
      begin
        if (Pos('#version=', aInfo.Strings[I]) > 0) then
        begin
          aRetorno := StringReplace(aInfo.Strings[I], '#version=', '', [rfReplaceAll]);
          Break;
        end;
      end;
    finally
      aInfo.Free;
    end;
  end;

  Result := aRetorno;
end;

{*
procedure TFrmAutoUpgrade.ACBrDownloadAfterDownload(Sender: TObject);
var
  aProcesso,
  aComando : String;
begin
  if (ACBrDownload.DownloadNomeArq = UPGRADE_AGIL) then
  begin
    aComando := ExtractFilePath(ParamStr(0)) + UPGRADE_AGIL;
    ShowInformation('Atualização Agil', 'Esta aplicação será fechada para que o processo de atualização seja iniciado.');

    ShellExecute(Handle, 'Open', PChar(aComando), PChar(gPersonalizaEmpresa.InternalName), '', SW_NORMAL);

    Application.Terminate;

    // Remover processo da memória do Windows
    aProcesso := ParamStr(0);
    aProcesso := StringReplace(aProcesso, ExtractFilePath(aProcesso), '', [rfReplaceAll]);
    KillTask(aProcesso);
  end;
end;

procedure TFrmAutoUpgrade.ACBrDownloadHookMonitor(Sender: TObject; const BytesToDownload,
  BytesDownloaded: Integer; const AverageSpeed: Double; const Hour, Min, Sec: Word);
var
  sConnectionInfo: string;
begin
  lblProgresso.Caption := ACBrDownload.DownloadNomeArq;
  prgBrAtualizacao.Position := BytesDownloaded;

  sConnectionInfo := sConnectionInfo + ' - Tempo Restante: ' +
                     Format('%.2d:%.2d:%.2d', [Sec div 3600, (Sec div 60) mod 60, Sec mod 60]);

  sConnectionInfo := FormatFloat('0.00 KB/s'  , AverageSpeed) + sConnectionInfo;
  sConnectionInfo := FormatFloat('###,###,##0', BytesDownloaded / 1024) + ' / ' +
                     FormatFloat('###,###,##0', BytesToDownload / 1024) + ' KB - Velocidade: ' + sConnectionInfo;

  lblProgresso.Caption := sConnectionInfo;
end;

procedure TFrmAutoUpgrade.ACBrDownloadHookStatus(Sender: TObject; Reason: THookSocketReason;
  const BytesToDownload, BytesDownloaded: Integer);
begin
  case Reason of
    HR_Connect :
    begin
      prgBrAtualizacao.Position   := 0;
      btnVerificarUpgrade.Enabled := False;
      lblURLApp.Enabled := False;
    end;

   HR_ReadCount :
     begin
       prgBrAtualizacao.Max        := BytesToDownload;
       prgBrAtualizacao.Position   := BytesDownloaded;
     end;

   HR_SocketClose :
     begin
       case ACBrDownload.DownloadStatus of
         TDownloadStatus.stStop :
           begin
             prgBrAtualizacao.Position := 0;
             lblProgresso.Caption := 'Download Encerrado...';
           end;

         TDownloadStatus.stPause :
           lblProgresso.Caption := 'Download Pausado...';

         TDownloadStatus.stDownload :
           lblProgresso.Caption := 'Download Finalizado - Arquivo: ' + ACBrDownload.DownloadNomeArq;
       end;

       btnVerificarUpgrade.Enabled := True;
       lblURLApp.Enabled := True;
     end;
  end;
end;
*}

function TFrmAutoUpgrade.BaixarHTTP(const aUrl, aArquivo: String): Boolean;
(*
  IMR - 11/12/2026 :
    Substitui o TACBrDownload (Synapse). O THTTPClient usa o WinHTTP do Windows: HTTPS sem as DLLs do
    OpenSSL, redirecionamentos (301/302) e proxy do Windows. O conteúdo é gravado em "<arquivo>.part"
    e só substitui o arquivo final quando o servidor responde 200 com o tamanho informado. Em caso de
    falha retorna False e descreve o erro em FErroDownload.
    Pode ser chamado fora da thread principal (AtivarUpgradeAutomatico roda em TTask): nesse caso a
    tela não é atualizada.
*)
var
  aHTTP       : THTTPClient;
  aResposta   : IHTTPResponse;
  aStream     : TFileStream;
  aTemp       : String;
  aTamanho    : Int64;
  aMainThread : Boolean;
begin
  Result        := False;
  aTamanho      := 0;
  FErroDownload := EmptyStr;
  aTemp         := aArquivo + '.part';
  aMainThread   := (TThread.CurrentThread.ThreadID = MainThreadID);

  if aMainThread then
  begin
    prgBrAtualizacao.Position   := 0;
    btnVerificarUpgrade.Enabled := False;
    lblURLApp.Enabled           := False;
    lblProgresso.Caption        := 'Baixando ' + ExtractFileName(aArquivo) + '...';
    Self.Update;
  end;

  aHTTP := THTTPClient.Create;
  try
    try
      aHTTP.HandleRedirects   := True;
      aHTTP.ConnectionTimeout := 30000;  // 30 segundos
      aHTTP.ResponseTimeout   := 300000; // 5 minutos
      if aMainThread then
        aHTTP.OnReceiveData := ReceberDados;

      if FileExists(aTemp) then
        DeleteFile(aTemp);

      aStream := TFileStream.Create(aTemp, fmCreate);
      try
        aResposta := aHTTP.Get(aUrl, aStream);
        aTamanho  := aStream.Size;
      finally
        aStream.Free;
      end;

      if (aResposta.StatusCode <> 200) then
        FErroDownload := Format('O servidor respondeu %d - %s.'#13'%s', [aResposta.StatusCode, aResposta.StatusText, aUrl])
      else
      if (aResposta.ContentLength > 0) and (aResposta.ContentLength <> aTamanho) then
        FErroDownload := Format('Download incompleto (%d de %d bytes).'#13'%s', [aTamanho, aResposta.ContentLength, aUrl])
      else
      if FileExists(aArquivo) and (not DeleteFile(aArquivo)) then
        FErroDownload := Format('Não foi possível substituir o arquivo "%s" (arquivo em uso?).', [aArquivo])
      else
      if not RenameFile(aTemp, aArquivo) then
        FErroDownload := Format('Não foi possível gravar o arquivo "%s".', [aArquivo])
      else
        Result := True;
    except
      On E : Exception do
        FErroDownload := E.Message + #13 + aUrl;
    end;
  finally
    aHTTP.Free;

    if FileExists(aTemp) then
      DeleteFile(aTemp);

    if aMainThread then
    begin
      btnVerificarUpgrade.Enabled := True;
      lblURLApp.Enabled           := True;

      if Result then
        lblProgresso.Caption := 'Download Finalizado - Arquivo: ' + ExtractFileName(aArquivo)
      else
        lblProgresso.Caption := 'Falha no download - Arquivo: ' + ExtractFileName(aArquivo);
    end;
  end;
end;

procedure TFrmAutoUpgrade.ReceberDados(const Sender: TObject; AContentLength: Int64; AReadCount: Int64;
  var AAbort: Boolean);
begin
  // IMR - 11/12/2026 : Progresso do THTTPClient (ligado só na thread principal, ver BaixarHTTP)
  if (AContentLength > 0) then
  begin
    prgBrAtualizacao.Max      := 100;
    prgBrAtualizacao.Position := Trunc(AReadCount * 100 / AContentLength);
  end;

  lblProgresso.Caption := FormatFloat('###,###,##0', AReadCount / 1024) + ' / ' +
                          FormatFloat('###,###,##0', AContentLength / 1024) + ' KB';
  Self.Update;
end;

procedure TFrmAutoUpgrade.ExecutarAtualizador;
(*
  IMR - 11/12/2026 :
    Antes em ACBrDownloadAfterDownload. O atualizador passa a ser iniciado com a pasta do executável
    como pasta de trabalho.
*)
var
  aProcesso,
  aComando : String;
begin
  aComando := ExtractFilePath(ParamStr(0)) + UPGRADE_AGIL;
  ShowInformation('Atualização Agil', 'Esta aplicação será fechada para que o processo de atualização seja iniciado.');

  ShellExecute(0, 'Open', PChar(aComando), PChar(gPersonalizaEmpresa.InternalName), PChar(ExtractFilePath(ParamStr(0))), SW_NORMAL);

  Application.Terminate;

  // Remover processo da memória do Windows
  aProcesso := ParamStr(0);
  aProcesso := StringReplace(aProcesso, ExtractFilePath(aProcesso), '', [rfReplaceAll]);
  KillTask(aProcesso);
end;

initialization
  FormFunction.RegisterForm('FrmAutoUpgrade', TFrmAutoUpgrade);

end.
