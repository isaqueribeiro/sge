unit UGrAtualizarSistemas;

interface

uses
  Winapi.ShellAPI,
  // IMR - 11/12/2026 : Download pelo THTTPClient (HTTPS nativo do Windows), no lugar do TACBrDownload
  System.Net.HttpClient,
  System.Net.URLClient,

  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.ComCtrls, Vcl.Buttons,
  Vcl.ExtCtrls, dxGDIPlusClasses;

type
  TFrmAtualizarSistemas = class(TForm)
    PrgBrDownloads: TProgressBar;
    lConnectionInfo: TLabel;
    bDownload: TBitBtn;
    bPause: TBitBtn;
    bStop: TBitBtn;
    Bevel1: TBevel;
    PnlBanner: TPanel;
    PrgBrArquivos: TProgressBar;
    LblFileDownload: TLabel;
    imgUpgrade: TImage;
    mmInforme: TMemo;
    ImgCompany: TImage;
    procedure FormCreate(Sender: TObject);
    procedure bDownloadClick(Sender: TObject);
    procedure bPauseClick(Sender: TObject);
    procedure bStopClick(Sender: TObject);
  private
    { Private declarations }
    aSistemasAgil     ,
    aArquivosInfoHTTP ,
    aListaArquivosURL : TStringList;
    FPastaBackup : String;
    FErrosDescompactacao : String;
    FErrosDownload : String;
    FArquivoAtual  : String;
    FCancelar      : Boolean;
    FUltimaTela    : Cardinal;

    procedure GerarListaSistemasAgil;
    procedure BaixarVersaoInfo;
    procedure BaixandoVersaoInfo;
    procedure VersaoInfoBaixado(Sender: TObject);

    procedure VerificarVersao(const ForcarDownload : Boolean);
    procedure MontarListaURL;
//    procedure BaixarBaixarArquivos(const PastaBackup : String);
    procedure BackupArquivo(const PastaBackup, aFileName : TFileName);
    procedure BaixarArquivos;
    procedure BaixandoArquivos;
    procedure ArquivosBaixados(Sender: TObject);
    procedure ObterPastasSchemas(const aPastas : TStrings);
    procedure DescompactarArquivo(const aFileName : TFileName);
    procedure ReceberDados(const Sender: TObject; AContentLength: Int64; AReadCount: Int64; var AAbort: Boolean);

    function BaixarHTTP(const aUrl, aArquivo : String; out aErro : String) : Boolean;

    function ExisteConexaoComInternet : Boolean;
    function ObterDiretorioExecutavel : String;
    function ObterVersaoHTTP(const aSistema : String) : String;
    function ObterMessageHTTP(const aSistema : String) : String;
    function ObterIdVersaoHTTP(const sVersao : String) : Currency;
    function ObterListaURLArquivosHTTP(const sArquivoInfoHTTP : TFileName) : TStringList;
  public
    { Public declarations }
    property SistemasAgil : TStringList read aSistemasAgil;
    property ArquivosInfoHTTP : TStringList read aArquivosInfoHTTP;
    property ListaArquivosURL : TStringList read aListaArquivosURL;

    function PrecisaAtualizarSistema : Boolean;
  end;

var
  FrmAtualizarSistemas: TFrmAtualizarSistemas;

implementation

{$R *.dfm}

uses
    WinInet
  , System.IniFiles
  , System.StrUtils
  , System.Zip
  , UConstantesDGE
  , UFuncoes;

procedure TFrmAtualizarSistemas.VerificarVersao(const ForcarDownload : Boolean);
var
  aSistema    ,
  aVersaoInfo : String;
  I : Integer;
begin
  for I := 0 to Pred(SistemasAgil.Count) do
  begin
    aSistema := SistemasAgil.Strings[I];

    if FileExists(aSistema) then
    begin
      if ForcarDownload then
        aArquivosInfoHTTP.Add( ObterDiretorioExecutavel + 'VersaoHTTP_' + ChangeFileExt(ExtractFileName(aSistema), '.inf') )
      else
      // Se a versão local for inferior a versão disponibilizada no servidor Web
      if GetExeVersionID(aSistema) < ObterIdVersaoHTTP(ObterVersaoHTTP(aSistema)) then
        aArquivosInfoHTTP.Add( ObterDiretorioExecutavel + 'VersaoHTTP_' + ChangeFileExt(ExtractFileName(aSistema), '.inf') );
    end;
  end;
end;

procedure TFrmAtualizarSistemas.FormCreate(Sender: TObject);
begin
  bDownload.Left := bStop.Left;
  bPause.Visible := False;
  bStop.Visible  := False;

  aSistemasAgil := TStringList.Create;
  aSistemasAgil.Clear;

  aArquivosInfoHTTP := TStringList.Create;
  aArquivosInfoHTTP.Clear;

  GerarListaSistemasAgil;

  mmInforme.Lines.Text := ObterMessageHTTP(ParamStr(1));
  if (mmInforme.Lines.Count > 16) then
    mmInforme.ScrollBars := TScrollStyle.ssVertical;
end;

procedure TFrmAtualizarSistemas.GerarListaSistemasAgil;
var
  aProcesso ,
  aSistemaParaAtualizar : String;
  I : Integer;
begin
  //aSistemaParaAtualizar := Trim(ParamStr(1)) + '.exe';
  aSistemaParaAtualizar := ObterDiretorioExecutavel + Trim(ParamStr(1)) + '.exe'; // IMR - 11/12/2026 : Pasta do executável, não a pasta de trabalho

  aSistemasAgil.Clear;

  if (aSistemaParaAtualizar = EmptyStr) or (not FileExists(aSistemaParaAtualizar)) then
  begin
    aSistemasAgil.Add(ObterDiretorioExecutavel + 'SGI.exe');
    aSistemasAgil.Add(ObterDiretorioExecutavel + 'SGO.exe');
    aSistemasAgil.Add(ObterDiretorioExecutavel + 'SGE.exe');
    aSistemasAgil.Add(ObterDiretorioExecutavel + 'SGE_PDV.exe');
  end
  else
    aSistemasAgil.Add(aSistemaParaAtualizar);

  // Remover processo da memória do Windows
  for I := 0 to Pred(aSistemasAgil.Count) do
  begin
    aProcesso := aSistemasAgil.Strings[I];
    aProcesso := StringReplace(aProcesso, ExtractFilePath(aProcesso), '', [rfReplaceAll]);
    KillTask(aProcesso);
  end;
end;

function TFrmAtualizarSistemas.ObterDiretorioExecutavel: String;
begin
  Result := ExtractFilePath(ParamStr(0));
end;

function TFrmAtualizarSistemas.ObterIdVersaoHTTP(const sVersao: String): Currency;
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

function TFrmAtualizarSistemas.ObterListaURLArquivosHTTP(const sArquivoInfoHTTP: TFileName): TStringList;
var
  aRetorno ,
  aArquivo : TStringList;
  aStr : String;
  I : Integer;
begin
  aRetorno := TStringList.Create;
  aArquivo := TStringList.Create;
  try
    aRetorno.Create;
    aArquivo.Create;

    if FileExists(sArquivoInfoHTTP) then
    begin
      aArquivo.LoadFromFile(sArquivoInfoHTTP);
      for I := 0 to aArquivo.Count - 1 do
      begin
        aStr := Trim(aArquivo.Strings[I]);
        if (AnsiUpperCase(Copy(aStr, 1, 4)) = AnsiUpperCase('#url')) then
          aRetorno.Add( Copy(aStr, Pos('=', aStr) + 1, Length(aStr)) );
      end;
    end;
  finally
    aArquivo.Free;

    Result := aRetorno;
  end;
end;

function TFrmAtualizarSistemas.ObterMessageHTTP(const aSistema: String): String;
var
  aRetorno    ,
  aVersaoInfo : String;
  aInfo : TStringList;
  I : Integer;
  aLer : Boolean;
begin
  aRetorno    := EmptyStr;
  aVersaoInfo := ObterDiretorioExecutavel + 'VersaoHTTP_' + ChangeFileExt(ExtractFileName(aSistema), '.inf');

  if FileExists(aVersaoInfo) then
  begin
    aInfo := TStringList.Create;
    aLer  := False;
    try
      aInfo.LoadFromFile(aVersaoInfo);
      for I := 0 to aInfo.Count - 1 do
      begin
        if not aLer then
          aLer := (Pos('#message=', aInfo.Strings[I]) > 0);

        if aLer then
        begin
          if (aRetorno = EmptyStr) then
            aRetorno := Trim(aSistema + ' Versão ' + ObterVersaoHTTP(aSistema) + #13 + aInfo.Strings[I]) + #13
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

function TFrmAtualizarSistemas.ObterVersaoHTTP(const aSistema: String): String;
var
  aRetorno    ,
  aVersaoInfo : String;
  aInfo : TStringList;
  I : Integer;
begin
  aRetorno    := EmptyStr;
  aVersaoInfo := ObterDiretorioExecutavel + 'VersaoHTTP_' + ChangeFileExt(ExtractFileName(aSistema), '.inf');

  if FileExists(aVersaoInfo) then
  begin
    aInfo := TStringList.Create;
    try
      aInfo.LoadFromFile(aVersaoInfo);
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

function TFrmAtualizarSistemas.PrecisaAtualizarSistema: Boolean;
var
  aSistema : String;
begin
  //aSistema := Trim(ParamStr(1)) + '.exe';
  aSistema := ObterDiretorioExecutavel + Trim(ParamStr(1)) + '.exe'; // IMR - 11/12/2026 : Pasta do executável, não a pasta de trabalho
  if not FileExists(aSistema) then
    Result := False
   else
    Result := GetExeVersionID(aSistema) < ObterIdVersaoHTTP(ObterVersaoHTTP(aSistema));
end;

{*
procedure TFrmAtualizarSistemas.ACBrDownloadAfterDownload(Sender: TObject);
var
  aFileOLD ,
  aFileNEW : String;
begin
  TThread.Synchronize(TThread.Current, procedure
  begin
    // Tratamento para arquivos DLL
    if (Pos('._dll', ACBrDownload.DownloadNomeArq) > 0) then
    begin
      aFileOLD := '.\' + ACBrDownload.DownloadNomeArq;
      aFileNEW := ChangeFileExt(aFileOLD, '.dll');
      RenameFile(aFileOLD, aFileNEW);
      DeleteFile(aFileOLD);
    end;
  end);
end;

procedure TFrmAtualizarSistemas.ACBrDownloadHookMonitor(Sender: TObject; const BytesToDownload,
  BytesDownloaded: Integer; const AverageSpeed: Double; const Hour, Min, Sec: Word);
var
  sConnectionInfo: string;
begin
  TThread.Synchronize(TThread.Current, procedure
  begin
    LblFileDownload.Caption := '.\' + ACBrDownload.DownloadNomeArq;
    PrgBrDownloads.Position := BytesDownloaded;

    sConnectionInfo := sConnectionInfo + ' - ' +
                       Format('%.2d:%.2d:%.2d', [Sec div 3600, (Sec div 60) mod 60, Sec mod 60]);

    sConnectionInfo := FormatFloat('0.00 KB/s'  , AverageSpeed) + sConnectionInfo;
    sConnectionInfo := FormatFloat('###,###,##0', BytesDownloaded / 1024) + ' / ' +
                       FormatFloat('###,###,##0', BytesToDownload / 1024) + ' KB - ' + sConnectionInfo;

    lConnectionInfo.Caption := sConnectionInfo;
  end);
end;

procedure TFrmAtualizarSistemas.ACBrDownloadHookStatus(Sender: TObject; Reason: THookSocketReason;
  const BytesToDownload, BytesDownloaded: Integer);
begin
  TThread.Synchronize(TThread.Current, procedure
  begin
    case Reason of
      HR_Connect :
       begin
         PrgBrDownloads.Position := 0;
         bDownload.Enabled := False;
         bPause.Enabled    := True;
         bStop.Enabled     := True;
       end;

      HR_ReadCount :
       begin
         PrgBrDownloads.Max        := BytesToDownload;
         PrgBrDownloads.Position   := BytesDownloaded;
       end;

      HR_SocketClose :
       begin
         case ACBrDownload.DownloadStatus of
           TDownloadStatus.stStop :
             begin
               PrgBrDownloads.Position := 0;
               lConnectionInfo.Caption := 'Download Encerrado...';
               LblFileDownload.Caption := 'File(s).';
             end;

           TDownloadStatus.stPause :
             lConnectionInfo.Caption := 'Download Pausado...';

           TDownloadStatus.stDownload :
           begin
             lConnectionInfo.Caption := 'Download Finalizado.';
             LblFileDownload.Caption := 'Arquivo(s) baixado(s).';
           end;
         end;

         bDownload.Enabled := True;
         bPause.Enabled    := False;
         bStop.Enabled     := False;
       end;
    end;
  end);
end;
*}

function TFrmAtualizarSistemas.BaixarHTTP(const aUrl, aArquivo: String; out aErro: String): Boolean;
(*
  IMR - 11/12/2026 :
    Substitui o TACBrDownload (Synapse). O THTTPClient usa o WinHTTP do Windows: HTTPS sem as DLLs do
    OpenSSL, redirecionamentos (301/302) e proxy do Windows.
    O conteúdo é gravado em "<arquivo>.part" e só substitui o arquivo final quando o servidor responde
    200 com o tamanho informado. Em caso de falha retorna False e descreve o erro em aErro; o arquivo
    existente não é alterado.
    Executado nas threads de download (BaixandoVersaoInfo e BaixandoArquivos).
*)
var
  aHTTP     : THTTPClient;
  aResposta : IHTTPResponse;
  aStream   : TFileStream;
  aTemp     : String;
  aTamanho  : Int64;
begin
  Result   := False;
  aErro    := EmptyStr;
  aTemp    := aArquivo + '.part';
  aTamanho := 0;

  aHTTP := THTTPClient.Create;
  try
    try
      aHTTP.HandleRedirects   := True;
      aHTTP.ConnectionTimeout := 30000;  // 30 segundos
      aHTTP.ResponseTimeout   := 300000; // 5 minutos
      aHTTP.OnReceiveData     := ReceberDados;

      if FileExists(aTemp) then
        DeleteFile(aTemp);

      aStream := TFileStream.Create(aTemp, fmCreate);
      try
        aResposta := aHTTP.Get(aUrl, aStream);
        aTamanho  := aStream.Size;
      finally
        aStream.Free;
      end;

      if FCancelar then
        aErro := 'Download cancelado.'
      else
      if (aResposta.StatusCode <> 200) then
        aErro := Format('O servidor respondeu %d - %s.', [aResposta.StatusCode, aResposta.StatusText])
      else
      if (aResposta.ContentLength > 0) and (aResposta.ContentLength <> aTamanho) then
        aErro := Format('Download incompleto (%d de %d bytes).', [aTamanho, aResposta.ContentLength])
      else
      if FileExists(aArquivo) and (not DeleteFile(aArquivo)) then
        aErro := 'Não foi possível substituir o arquivo (arquivo em uso?).'
      else
      if not RenameFile(aTemp, aArquivo) then
        aErro := 'Não foi possível gravar o arquivo.'
      else
        Result := True;
    except
      On E : Exception do
        if FCancelar then
          aErro := 'Download cancelado.'
        else
          aErro := E.Message;
    end;
  finally
    aHTTP.Free;

    if FileExists(aTemp) then
      DeleteFile(aTemp);
  end;
end;

procedure TFrmAtualizarSistemas.ReceberDados(const Sender: TObject; AContentLength: Int64; AReadCount: Int64;
  var AAbort: Boolean);
(*
  IMR - 11/12/2026 :
    Progresso do THTTPClient (substitui ACBrDownloadHookMonitor/ACBrDownloadHookStatus). Executado na
    thread de download: a tela é atualizada por TThread.Synchronize, no máximo a cada 200 ms.
*)
var
  aAgora : Cardinal;
  aTotal ,
  aLido  : Int64;
begin
  AAbort := FCancelar;

  aAgora := TThread.GetTickCount;
  if ((aAgora - FUltimaTela) < 200) and ((AContentLength <= 0) or (AReadCount < AContentLength)) then
    Exit;

  FUltimaTela := aAgora;
  aTotal := AContentLength;
  aLido  := AReadCount;

  TThread.Synchronize(nil, procedure
  begin
    LblFileDownload.Caption := FArquivoAtual;

    if (aTotal > 0) then
    begin
      PrgBrDownloads.Max      := 100;
      PrgBrDownloads.Position := Trunc(aLido * 100 / aTotal);
    end;

    lConnectionInfo.Caption := FormatFloat('###,###,##0', aLido / 1024) + ' / ' +
                               FormatFloat('###,###,##0', aTotal / 1024) + ' KB';
  end);
end;

{*
procedure TFrmAtualizarSistemas.MontarListaURL;
var
  I : Integer;
  aListaURL : TStringList;
begin
  aListaArquivosURL := TStringList.Create;
  try
    aListaArquivosURL.BeginUpdate;
    aListaArquivosURL.Clear;

    for I := 0 to Pred(ArquivosInfoHTTP.Count) do
    begin
      aListaURL := ObterListaURLArquivosHTTP(ArquivosInfoHTTP.Strings[I]);
      if (aListaURL.Count > 0) then
        aListaArquivosURL.AddStrings( aListaURL );
    end;
  finally
    aListaArquivosURL.EndUpdate;
    PrgBrArquivos.Max := I; //Pred(aListaArquivosURL.Count);
  end;
end;
*}

procedure TFrmAtualizarSistemas.MontarListaURL;
(*
  IMR - 11/12/2026 :
    O máximo da barra de arquivos passa a ser a quantidade de URLs (antes usava a variável do laço
    após o laço) e a lista de cada .inf é liberada.
*)
var
  I : Integer;
  aListaURL : TStringList;
begin
  aListaArquivosURL := TStringList.Create;
  try
    aListaArquivosURL.BeginUpdate;
    aListaArquivosURL.Clear;

    for I := 0 to Pred(ArquivosInfoHTTP.Count) do
    begin
      aListaURL := ObterListaURLArquivosHTTP(ArquivosInfoHTTP.Strings[I]);
      try
        if (aListaURL.Count > 0) then
          aListaArquivosURL.AddStrings( aListaURL );
      finally
        aListaURL.Free;
      end;
    end;
  finally
    aListaArquivosURL.EndUpdate;
    PrgBrArquivos.Max      := aListaArquivosURL.Count;
    PrgBrArquivos.Position := 0;
  end;
end;

procedure TFrmAtualizarSistemas.BackupArquivo(const PastaBackup, aFileName: TFileName);
var
  aBackup : String;
begin
  aBackup := ExtractFileName(aFileName);
  ForceDirectories(PastaBackup);

  if not FileExists(PastaBackup + aBackup) then
    CopyFile(PChar(aFileName), PChar(PastaBackup + aBackup), True);
end;

//procedure TFrmAtualizarSistemas.BaixarBaixarArquivos(const PastaBackup : String);
//var
//  I : Integer;
//  aApp  ,
//  aURL  ,
//  aFile : String;
//  aStr  : TStringList;
//begin
//  PrgBrArquivos.Max := aListaArquivosURL.Count - 1;
//
//  for I := 0 to ListaArquivosURL.Count - 1 do
//  begin
//    aURL := ListaArquivosURL.Strings[I];
//    aStr := TStringList.Create;
//    Split('/', aURL, aStr);
//    aFile := aStr[aStr.Count - 1];
//
//    BackupArquivo(PastaBackup, aFile);
//
//    ACBrDownload.DownloadUrl     := aURL;
//    ACBrDownload.DownloadNomeArq := aFile;
//    ACBrDownload.DownloadDest    := '.\';
//
//    ACBrDownload.StartDownload;
//
//    PrgBrArquivos.Position := I;
//  end;
//
//  PrgBrDownloads.Position := PrgBrDownloads.Max;
//
//  if (PrgBrArquivos.Position = PrgBrArquivos.Max) then
//    Application.MessageBox('Arquivos de sistema atualizados como sucesso', 'Atualizar Sistemas Ágil', MB_ICONINFORMATION);
//end;
//
procedure TFrmAtualizarSistemas.BaixarArquivos;
var
  aThread : TThread;
begin
  aThread := TThread.CreateAnonymousThread(BaixandoArquivos);
  aThread.OnTerminate := ArquivosBaixados;
  aThread.Start;
end;

{*
procedure TFrmAtualizarSistemas.BaixandoArquivos;
var
  I : Integer;
  aApp  ,
  aURL  ,
  aFile : String;
  aStr  : TStringList;
begin
  for I := 0 to Pred(ListaArquivosURL.Count) do
  begin
    aURL := ListaArquivosURL.Strings[I];
    aStr := TStringList.Create;
    Split('/', aURL, aStr);
    aFile := aStr[aStr.Count - 1];

    BackupArquivo(FPastaBackup, aFile);

    ACBrDownload.DownloadUrl     := aURL;
    ACBrDownload.DownloadNomeArq := aFile;
    ACBrDownload.DownloadDest    := '.\';

    ACBrDownload.StartDownload;

    // IMR - 11/12/2026 : Pacotes *.zip baixados são descompactados automaticamente
    DescompactarArquivo(ExpandFileName('.\' + aFile));

    TThread.Synchronize(TThread.Current, procedure
    begin
      PrgBrArquivos.Position := I;
    end);
  end;
end;

procedure TFrmAtualizarSistemas.ArquivosBaixados(Sender: TObject);
var
  aSistema : String;
begin
  bDownload.Enabled := True;
  PrgBrDownloads.Position := PrgBrDownloads.Max;

  if (Sender is TThread) then
  begin
    if Assigned(TThread(Sender).FatalException) then
      Application.MessageBox(PChar('Erro ao tentar baixar arquivos.' + #13 + Exception(TThread(Sender).FatalException).Message), 'Erro!', MB_ICONERROR)
    else
    begin
      if (PrgBrArquivos.Position = PrgBrArquivos.Max) then
        Application.MessageBox('Arquivos de sistema atualizados como sucesso', 'Atualizar Sistemas Ágil', MB_ICONINFORMATION);

      // IMR - 11/12/2026 : Falhas na descompactação de pacotes não interrompem a atualização
      if (FErrosDescompactacao <> EmptyStr) then
        Application.MessageBox(PChar('Não foi possível descompactar o(s) pacote(s) abaixo:' + #13#13 + FErrosDescompactacao),
          'Atualizar Sistemas Ágil', MB_ICONWARNING);

      aSistema := Trim(ParamStr(1));
      if (aSistema <> EmptyStr) then
      begin
        aSistema := aSistema + '.exe';

        ShellExecute(Handle, 'Open', PChar(aSistema), '', '', SW_NORMAL);
        Application.Terminate;
      end;
    end;
  end;
end;
*}

procedure TFrmAtualizarSistemas.BaixandoArquivos;
(*
  IMR - 11/12/2026 :
    - Download pelo THTTPClient (BaixarHTTP), gravado na pasta do executável (antes, na pasta de trabalho);
    - Arquivos "*._dll" são gravados diretamente como "*.dll" (antes a renomeação falhava quando a DLL já
      existia e o arquivo baixado era excluído, ou seja, a DLL nunca era atualizada);
    - Falhas de download são registradas em FErrosDownload e informadas ao final; o arquivo atual é mantido;
    - Pacotes *.zip baixados são descompactados automaticamente (DescompactarArquivo).
  IMR - 16/12/2026 :
    - Arquivos "*._sql" são gravados como "*.sql". A CDN da Hostinger (gestaoagil.online) responde 403 a
      qualquer URL terminada em ".sql"; os scripts de atualização da base são publicados como "*._sql".
*)
var
  I : Integer;
  aURL     ,
  aFile    ,
  aDestino ,
  aErro    : String;
begin
  for I := 0 to Pred(ListaArquivosURL.Count) do
  begin
    if FCancelar then
      Break;

    aURL  := Trim(ListaArquivosURL.Strings[I]);
    aFile := Copy(aURL, LastDelimiter('/', aURL) + 1, MaxInt);

    // Artifício para os servidores que bloqueiam a publicação de *.dll
    if SameText(ExtractFileExt(aFile), '._dll') then
      aFile := ChangeFileExt(aFile, '.dll')
    else
    // Artifício para os servidores que bloqueiam o download de *.sql (CDN da Hostinger)
    if SameText(ExtractFileExt(aFile), '._sql') then
      aFile := ChangeFileExt(aFile, '.sql');

    aDestino      := ObterDiretorioExecutavel + aFile;
    FArquivoAtual := aFile;

    BackupArquivo(FPastaBackup, aDestino);

    if BaixarHTTP(aURL, aDestino, aErro) then
      DescompactarArquivo(aDestino)
    else
      FErrosDownload := FErrosDownload + aFile + ': ' + aErro + #13;

    TThread.Synchronize(nil, procedure
    begin
      PrgBrArquivos.Position := I + 1;
    end);
  end;
end;

procedure TFrmAtualizarSistemas.ArquivosBaixados(Sender: TObject);
(*
  IMR - 11/12/2026 :
    A mensagem de sucesso só aparece quando todos os arquivos foram baixados; caso contrário, lista os
    arquivos com falha. O sistema é reaberto pelo caminho completo, com a pasta do executável como pasta
    de trabalho.
*)
var
  aSistema : String;
begin
  bDownload.Enabled := True;
  PrgBrDownloads.Position := PrgBrDownloads.Max;

  if (Sender is TThread) then
  begin
    if Assigned(TThread(Sender).FatalException) then
      Application.MessageBox(PChar('Erro ao tentar baixar arquivos.' + #13 + Exception(TThread(Sender).FatalException).Message), 'Erro!', MB_ICONERROR)
    else
    begin
      if FCancelar then
        Application.MessageBox('Atualização cancelada. Os arquivos não baixados foram mantidos.', 'Atualizar Sistemas Ágil', MB_ICONWARNING)
      else
      if (FErrosDownload = EmptyStr) then
        Application.MessageBox('Arquivos de sistema atualizados como sucesso', 'Atualizar Sistemas Ágil', MB_ICONINFORMATION)
      else
        Application.MessageBox(PChar('Não foi possível baixar o(s) arquivo(s) abaixo. As versões atuais foram mantidas.' + #13#13 +
          FErrosDownload + #13 + 'Favor comunicar ao suporte.'), 'Atualizar Sistemas Ágil', MB_ICONWARNING);

      // Falhas na descompactação de pacotes não interrompem a atualização
      if (FErrosDescompactacao <> EmptyStr) then
        Application.MessageBox(PChar('Não foi possível descompactar o(s) pacote(s) abaixo:' + #13#13 + FErrosDescompactacao),
          'Atualizar Sistemas Ágil', MB_ICONWARNING);

      aSistema := Trim(ParamStr(1));
      if (aSistema <> EmptyStr) then
      begin
        aSistema := ObterDiretorioExecutavel + aSistema + '.exe';

        ShellExecute(0, 'Open', PChar(aSistema), '', PChar(ObterDiretorioExecutavel), SW_NORMAL);
        Application.Terminate;
      end;
    end;
  end;
end;

procedure TFrmAtualizarSistemas.ObterPastasSchemas(const aPastas: TStrings);
(*
  IMR - 11/12/2026 :
    Lista as pastas de schemas da NF-e configuradas no INI do sistema (chave "PathSchemas" das seções
    "Geral" e "<CNPJ>_Geral"). Sem configuração, usa a pasta "Schemas" do diretório do executável.
*)
var
  aIni    : TIniFile;
  aSecoes : TStringList;
  aSecao  ,
  aPasta  : String;
begin
  aIni    := TIniFile.Create(ObterDiretorioExecutavel + FILE_SETTINGS_INI);
  aSecoes := TStringList.Create;
  try
    aIni.ReadSections(aSecoes);

    for aSecao in aSecoes do
      if EndsText(INI_SECAO_GERAL, aSecao) then
      begin
        aPasta := Trim(aIni.ReadString(aSecao, 'PathSchemas', EmptyStr));
        if (aPasta <> EmptyStr) and (aPastas.IndexOf(IncludeTrailingPathDelimiter(aPasta)) < 0) then
          aPastas.Add(IncludeTrailingPathDelimiter(aPasta));
      end;

    if (aPastas.Count = 0) then
      aPastas.Add(ObterDiretorioExecutavel + 'Schemas\');
  finally
    aSecoes.Free;
    aIni.Free;
  end;
end;

procedure TFrmAtualizarSistemas.DescompactarArquivo(const aFileName: TFileName);
(*
  IMR - 11/12/2026 :
    Descompacta pacotes *.zip baixados na atualização e exclui o pacote em seguida.
    - Pacotes "Schemas*.zip" : descompactados em cada pasta de schemas da NF-e configurada (ObterPastasSchemas);
    - Demais pacotes         : descompactados no diretório do executável.
    O conteúdo do pacote deve estar na raiz do arquivo zip (sem subpastas).
*)
var
  aPastas : TStringList;
  aPasta  : String;
begin
  if (not SameText(ExtractFileExt(aFileName), '.zip')) or (not FileExists(aFileName)) then
    Exit;

  aPastas := TStringList.Create;
  try
    try
      if StartsText('Schemas', ExtractFileName(aFileName)) then
        ObterPastasSchemas(aPastas)
      else
        aPastas.Add(ObterDiretorioExecutavel);

      for aPasta in aPastas do
      begin
        ForceDirectories(aPasta);
        TZipFile.ExtractZipFile(aFileName, aPasta);
      end;

      DeleteFile(aFileName);
    except
      On E : Exception do
        FErrosDescompactacao := FErrosDescompactacao + ExtractFileName(aFileName) + ': ' + E.Message + #13;
    end;
  finally
    aPastas.Free;
  end;
end;

procedure TFrmAtualizarSistemas.BaixarVersaoInfo;
//var
//  aSistema    ,
//  aVersaoInfo : String;
//  I : Integer;
var
  aThread : TThread;
begin
//  for I := 0 to SistemasAgil.Count - 1 do
//  begin
//    aSistema := SistemasAgil.Strings[I];
//
//    if FileExists(aSistema) then
//    begin
//      aVersaoInfo := StringReplace(aSistema, '.exe', '_Upgrade.inf', [rfReplaceAll]);
//
//      //ACBrDownload.DownloadUrl     := DOWNLOAD_URL_AGIL_SOFTWARES_UPGRADE + ExtractFileName(aVersaoInfo);
//      ACBrDownload.DownloadUrl     := DOWNLOAD_URL_GERASYS_TI_DRH_UPGRADE + ExtractFileName(aVersaoInfo);
//      ACBrDownload.DownloadNomeArq := 'VersaoHTTP_' + ChangeFileExt(ExtractFileName(aSistema), '.inf');
//      ACBrDownload.DownloadDest    := '.\';
//
//      ACBrDownload.StartDownload;
//    end;
//  end;
  bDownload.Enabled := False;

  aThread := TThread.CreateAnonymousThread(BaixandoVersaoInfo);
  aThread.OnTerminate := VersaoInfoBaixado;
  aThread.Start;
end;

{*
procedure TFrmAtualizarSistemas.BaixandoVersaoInfo;
var
  aSistema    ,
  aVersaoInfo : String;
  I : Integer;
begin
(*
  IMR - 11/12/2026 :
    Servidor de atualização alterado para gestaoagil.online, acessado por HTTPS.
*)
  for I := 0 to SistemasAgil.Count - 1 do
  begin
    aSistema := SistemasAgil.Strings[I];

    if FileExists(aSistema) then
    begin
      aVersaoInfo := StringReplace(aSistema, '.exe', '_Upgrade.inf', [rfReplaceAll]);

      //ACBrDownload.DownloadUrl     := DOWNLOAD_URL_AGIL_SOFTWARES_UPGRADE + ExtractFileName(aVersaoInfo);
      //ACBrDownload.DownloadUrl     := DOWNLOAD_URL_GERASYS_TI_DRH_UPGRADE + ExtractFileName(aVersaoInfo);
      ACBrDownload.DownloadUrl     := 'https://' + DOWNLOAD_URL_GESTAO_AGIL_UPGRADE + ExtractFileName(aVersaoInfo);
      ACBrDownload.DownloadNomeArq := 'VersaoHTTP_' + ChangeFileExt(ExtractFileName(aSistema), '.inf');
      ACBrDownload.DownloadDest    := '.\';

      ACBrDownload.StartDownload;
    end;
  end;
end;
*}

procedure TFrmAtualizarSistemas.BaixandoVersaoInfo;
(*
  IMR - 11/12/2026 :
    Servidor de atualização alterado para gestaoagil.online, acessado por HTTPS.
    Download pelo THTTPClient (BaixarHTTP), gravado na pasta do executável. Quando o arquivo de versão
    de um sistema não pode ser baixado, a cópia local antiga é excluída (para não ser usada) e a falha
    é registrada em FErrosDownload.
*)
var
  aSistema     ,
  aVersaoInfo  ,
  aArquivoInfo ,
  aErro        : String;
  I : Integer;
begin
  for I := 0 to SistemasAgil.Count - 1 do
  begin
    if FCancelar then
      Break;

    aSistema := SistemasAgil.Strings[I];

    if FileExists(aSistema) then
    begin
      aVersaoInfo   := StringReplace(ExtractFileName(aSistema), '.exe', '_Upgrade.inf', [rfIgnoreCase]);
      aArquivoInfo  := ObterDiretorioExecutavel + 'VersaoHTTP_' + ChangeFileExt(ExtractFileName(aSistema), '.inf');
      FArquivoAtual := aVersaoInfo;

      if not BaixarHTTP('https://' + DOWNLOAD_URL_GESTAO_AGIL_UPGRADE + aVersaoInfo, aArquivoInfo, aErro) then
      begin
        if FileExists(aArquivoInfo) then
          DeleteFile(aArquivoInfo);

        FErrosDownload := FErrosDownload + aVersaoInfo + ': ' + aErro + #13;
      end;
    end;
  end;
end;

procedure TFrmAtualizarSistemas.VersaoInfoBaixado(Sender: TObject);
begin
  if (Sender is TThread) then
  begin
    if Assigned(TThread(Sender).FatalException) then
    begin
      bDownload.Enabled := True;
      Application.MessageBox(PChar('Erro ao tentar verificar a versão mais recente da aplicação.' + #13 + Exception(TThread(Sender).FatalException).Message), 'Erro!', MB_ICONERROR);
    end
    else
    begin
      VerificarVersao(True);

      mmInforme.Lines.Text := ObterMessageHTTP(ParamStr(1));
      if (mmInforme.Lines.Count > 16) then
        mmInforme.ScrollBars := TScrollStyle.ssVertical;

      MontarListaURL;
      BaixarArquivos;
    end;
  end;
end;

procedure TFrmAtualizarSistemas.bDownloadClick(Sender: TObject);
var
  aPastaBkp,
  aSistema : String;
begin
//  aPastaBkp := ExtractFilePath(ParamStr(0)) + 'files_bkp\' + FormatDateTime('yymmdd"_"hh"h"mm', Now) + '\';
//  ForceDirectories(aPastaBkp);
//
//  aArquivosInfoHTTP.Clear;
//
//  if not ExisteConexaoComInternet then
//    ShowMessage('Sem conexão!')
//  else
//  begin
//    BaixarVersaoInfo;
//    VerificarVersao(True);
//
//    mmInforme.Lines.Text := ObterMessageHTTP(ParamStr(1));
//    if (mmInforme.Lines.Count > 16) then
//      mmInforme.ScrollBars := TScrollStyle.ssVertical;
//
//    MontarListaURL;
//    BaixarBaixarArquivos(aPastaBkp);
//  end;
//
//  aSistema := Trim(ParamStr(1));
//  if (aSistema <> EmptyStr) then
//  begin
//    aSistema := aSistema + '.exe';
//
//    ShellExecute(Handle, 'Open', PChar(aSistema), '', '', SW_NORMAL);
//    Application.Terminate;
//  end;
  if not ExisteConexaoComInternet then
    ShowMessage('Sem conexão com a internet!')
  else
  begin
    aPastaBkp := ExtractFilePath(ParamStr(0)) + 'files_bkp\' + FormatDateTime('yymmdd"_"hh"h"mm', Now) + '\';
    ForceDirectories(aPastaBkp);
    FPastaBackup := aPastaBkp;
    FErrosDescompactacao := EmptyStr;
    FErrosDownload := EmptyStr; // IMR - 11/12/2026
    FCancelar      := False;
    FUltimaTela    := 0;

    aArquivosInfoHTTP.Clear;
    BaixarVersaoInfo;
  end;
end;

procedure TFrmAtualizarSistemas.bPauseClick(Sender: TObject);
begin
  //ACBrDownload.DownloadStatus := TDownloadStatus.stPause;
  ; // IMR - 11/12/2026 : O THTTPClient não tem pausa (botão já fica oculto em FormCreate)
end;

procedure TFrmAtualizarSistemas.bStopClick(Sender: TObject);
begin
  //ACBrDownload.DownloadStatus := TDownloadStatus.stStop;
  FCancelar := True; // IMR - 11/12/2026 : Interrompe o download atual e os seguintes
end;

function TFrmAtualizarSistemas.ExisteConexaoComInternet : Boolean;
var
  nFlags : Cardinal;
begin
  // Retorna True se houver conexão com a internet
  Result := InternetGetConnectedState(@nFlags, 0);
end;

end.
