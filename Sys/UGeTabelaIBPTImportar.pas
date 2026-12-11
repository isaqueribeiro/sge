unit UGeTabelaIBPTImportar;

interface

uses
  UGrPadrao,

  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, cxGraphics, cxLookAndFeels, Vcl.OleCtrls, SHDocVw,
  cxLookAndFeelPainters, Vcl.Menus, Vcl.ExtCtrls, Vcl.StdCtrls, cxButtons, ACBrBase,
  ACBrSocket, ACBrIBPTax, Data.DB, Datasnap.DBClient, ACBrNCMs, Vcl.ComCtrls,

  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.Stan.Error,
  FireDAC.DatS, FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Stan.Async, FireDAC.DApt,
  FireDAC.Comp.DataSet, FireDAC.Comp.Client,

  dxSkinsCore, dxSkinMcSkin, dxSkinOffice2007Green, dxSkinOffice2013DarkGray, dxSkinOffice2013LightGray,
  dxSkinOffice2013White, dxSkinOffice2016Colorful, dxSkinOffice2016Dark, dxSkinVisualStudio2013Blue,
  dxSkinVisualStudio2013Dark, dxSkinVisualStudio2013Light;

type
  TfrmGeTabelaIBPTImportar = class(TfrmGrPadrao)
    pnlConfirmacao: TPanel;
    btnConfirmar: TcxButton;
    btnCancelar: TcxButton;
    bvlConfirmacao: TBevel;
    GrpBxDownload: TGroupBox;
    ACBrIBPT: TACBrIBPTax;
    lblURL: TLabel;
    tmpCadastro: TClientDataSet;
    tmpCadastroNCM: TStringField;
    tmpCadastroEx: TIntegerField;
    tmpCadastroTabela: TIntegerField;
    tmpCadastroDescricao: TStringField;
    tmpCadastroAliqFedNacional: TFloatField;
    tmpCadastroAliqFedImportado: TFloatField;
    tmpCadastroAliqEstadual: TFloatField;
    tmpCadastroAliqMunicipal: TFloatField;
    dtsCadastro: TDataSource;
    btnDownload: TcxButton;
    lblInformacaoDownload: TLabel;
    ACBrNcms: TACBrNCMs;
    Bevel8: TBevel;
    GrpBxImportacao: TGroupBox;
    lblArquivo: TLabel;
    lblInformacaoImportacao: TLabel;
    edArquivo: TEdit;
    btnImportar: TcxButton;
    Bevel1: TBevel;
    GroupBox1: TGroupBox;
    Bevel2: TBevel;
    lblVigencia: TLabel;
    lblFonte: TLabel;
    lblChave: TLabel;
    lblQtdeItem: TLabel;
    lblVersao: TLabel;
    opdImportar: TOpenDialog;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    prgImportacao: TProgressBar;
    WebBrowser: TWebBrowser;
    edURL: TComboBox;
    qryTabelaIBPT: TFDQuery;
    updTabelaIBPT: TFDUpdateSQL;
    qryTabelaIBPTID_IBPT: TFDAutoIncField;
    qryTabelaIBPTNCM_IBPT: TStringField;
    qryTabelaIBPTEX_IBPT: TStringField;
    qryTabelaIBPTTABELA_IBPT: TStringField;
    qryTabelaIBPTDESCRICAO_IBPT: TMemoField;
    qryTabelaIBPTATIVO: TSmallintField;
    qryTabelaIBPTALIQNACIONAL_IBPT: TFMTBCDField;
    qryTabelaIBPTALIQINTERNACIONAL_IBPT: TFMTBCDField;
    qryTabelaIBPTALIQESTADUAL_IBPT: TFMTBCDField;
    qryTabelaIBPTALIQMUNICIPAL_IBPT: TFMTBCDField;
    procedure btnDownloadClick(Sender: TObject);
    procedure btnImportarClick(Sender: TObject);
    procedure ACBrIBPTErroImportacao(const ALinha, AErro: string);
    procedure btnCancelarClick(Sender: TObject);
    procedure btnConfirmarClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    { Private declarations }
    function GravarRegistros : Boolean;
    function BaixarTabelaHTTP(const aUrl : String; const aTabela : TStringList; out aErro : String) : Boolean;
  public
    { Public declarations }
    procedure RegistrarRotinaSistema; override;
  end;

(*
  Tabelas:
  - SYS_IBPT

  Views:

  Procedures:

*)

  function ImportarTabelaIBPT(const AOnwer : TComponent) : Boolean;

implementation

{$R *.dfm}

uses
  System.Net.HttpClient, // IMR - 11/12/2026 : Download da tabela pelo THTTPClient (HTTPS nativo do Windows)
  System.Net.URLClient,
  UConstantesDGE, UDMRecursos, UDMBusiness;

function ImportarTabelaIBPT(const AOnwer : TComponent) : Boolean;
var
  AForm : TfrmGeTabelaIBPTImportar;
begin
  AForm := TfrmGeTabelaIBPTImportar.Create(AOnwer);
  try
    Result := (AForm.ShowModal = mrOk);
  finally
    AForm.Free;
  end;
end;

procedure TfrmGeTabelaIBPTImportar.ACBrIBPTErroImportacao(const ALinha,
  AErro: string);
begin
  lblInformacaoDownload.Caption    := ALinha + ' - ' + AErro;
  lblInformacaoDownload.Font.Color := clRed;
end;

procedure TfrmGeTabelaIBPTImportar.btnCancelarClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TfrmGeTabelaIBPTImportar.btnConfirmarClick(Sender: TObject);
begin
  if ShowConfirmation('Confirma a importação dos registros do arquivo?') then
    if GravarRegistros then
      ModalResult := mrOk;
end;

function TfrmGeTabelaIBPTImportar.BaixarTabelaHTTP(const aUrl: String; const aTabela: TStringList; out aErro: String): Boolean;
(*
  IMR - 11/12/2026 :
    Baixa a tabela IBPT (.csv) pelo THTTPClient, que usa o WinHTTP do Windows: HTTPS sem as DLLs do
    OpenSSL, redirecionamentos (301/302) e proxy do Windows. O conteúdo é lido como ANSI, ou como UTF-8
    quando o servidor informa esse charset (mesmo critério do ACBrIBPT.DownloadTabela).
*)
var
  aHTTP     : THTTPClient;
  aResposta : IHTTPResponse;
  aConteudo : TMemoryStream;
begin
  Result := False;
  aErro  := EmptyStr;

  aHTTP     := THTTPClient.Create;
  aConteudo := TMemoryStream.Create;
  try
    try
      aHTTP.HandleRedirects   := True;
      aHTTP.ConnectionTimeout := 30000;  // 30 segundos
      aHTTP.ResponseTimeout   := 300000; // 5 minutos

      aResposta := aHTTP.Get(aUrl, aConteudo);

      if (aResposta.StatusCode <> 200) then
        aErro := Format('O servidor respondeu %d - %s.'#13'%s', [aResposta.StatusCode, aResposta.StatusText, aUrl])
      else
      begin
        aConteudo.Position := 0;

        if SameText(aResposta.ContentCharSet, 'utf-8') then
          aTabela.LoadFromStream(aConteudo, TEncoding.UTF8)
        else
          aTabela.LoadFromStream(aConteudo, TEncoding.ANSI);

        Result := (aTabela.Count > 0);
        if not Result then
          aErro := 'O arquivo baixado está vazio.'#13 + aUrl;
      end;
    except
      On E : Exception do
        aErro := E.Message + #13 + aUrl;
    end;
  finally
    aConteudo.Free;
    aHTTP.Free;
  end;
end;

procedure TfrmGeTabelaIBPTImportar.btnDownloadClick(Sender: TObject);
var
  sArquivo ,
  sErro    : String;
  aTabela  : TStringList;
begin
  if Trim(edURL.Text) = EmptyStr then
  begin
    ShowWarning('Favor informar a URL para download do arquivo.');
    Exit;
  end;

  Screen.Cursor := crHourGlass;
  try
    lblInformacaoDownload.Font.Color := clNavy;
    lblInformacaoDownload.Caption := 'Download em execução.... Aguarde!';
    lblInformacaoDownload.Visible := True;

    ACBrIBPT.Arquivo.Clear;

    if Pos('drive.google', edURL.Text) > 0 then
    begin
      WebBrowser.Height := 1;
      WebBrowser.Width  := 1;
      WebBrowser.Navigate(Trim(edURL.Text));
    end
    else
    begin
      btnDownload.Enabled := False;
      Application.ProcessMessages;

      (*
        IMR - 11/12/2026 :
          Download pelo THTTPClient (BaixarTabelaHTTP), no lugar do ACBrIBPT.DownloadTabela (Synapse), que
          para HTTPS exige as DLLs do OpenSSL. A tabela baixada é carregada por ACBrIBPT.AbrirTabela.
      *)
      //ACBrIBPT.URLDownload := Trim(edURL.Text);
      //if ACBrIBPT.DownloadTabela then
      //  btnImportar.Click;
      aTabela := TStringList.Create;
      try
        if not BaixarTabelaHTTP(Trim(edURL.Text), aTabela, sErro) then
          ShowWarning('Não foi possível baixar a tabela IBPT.' + #13#13 + sErro)
        else
        if ACBrIBPT.AbrirTabela(aTabela) then
          btnImportar.Click
        else
        begin
          ACBrIBPT.Arquivo.Clear;
          ShowWarning('O arquivo baixado não contém registros da tabela IBPT.' + #13#13 + Trim(edURL.Text));
        end;
      finally
        aTabela.Free;
      end;
    end;
  finally
    Screen.Cursor := crDefault;
    lblInformacaoDownload.Visible := False;
    btnDownload.Enabled := True;
  end;
end;

procedure TfrmGeTabelaIBPTImportar.btnImportarClick(Sender: TObject);
var
  I  : Integer;
  ok : Boolean;
  s  : String;
begin
  ok := (ACBrIBPT.Arquivo.Count > 0);
  s  := EmptyStr;

  if not ok then
  begin
    ok := opdImportar.Execute;
    if ok then
      s := Trim(opdImportar.FileName);
  end;

  with ACBrIBPT do
    if ok then
    begin
      edArquivo.Text := s;
      if AbrirTabela(edArquivo.Text) then
      begin
        lblInformacaoImportacao.Font.Color := clNavy;
        lblInformacaoImportacao.Caption    := 'Importação em execução.... Aguarde!';
        lblInformacaoImportacao.Visible    := True;

        lblVersao.Visible   := True;
        lblVigencia.Visible := True;
        lblChave.Visible    := True;
        lblFonte.Visible    := True;
        lblQtdeItem.Visible := True;

        lblVersao.Caption   := VersaoArquivo;
        lblVigencia.Caption := Format('%s a %s', [DateToStr(VigenciaInicio), DateToStr(VigenciaFim)]);
        lblChave.Caption    := ChaveArquivo;
        lblFonte.Caption    := Fonte;

        if tmpCadastro.Active then
          while not tmpCadastro.Eof do
            tmpCadastro.Delete;

        tmpCadastro.Close;
        tmpCadastro.CreateDataSet;
        tmpCadastro.DisableControls;
        try
          lblQtdeItem.Caption    := '0';
          prgImportacao.Position := 0;
          prgImportacao.Max      := ACBrIBPT.Itens.Count;
          prgImportacao.Visible  := True;

          for I := 0 to ACBrIBPT.Itens.Count - 1 do
          begin
            lblInformacaoImportacao.Caption := 'Importando ' + QuotedStr(Itens[I].NCM) + '.... Aguarde!';

            tmpCadastro.Append;
            tmpCadastroNCM.AsString             := Itens[I].NCM;
            tmpCadastroDescricao.AsString       := Itens[I].Descricao;
            tmpCadastroEx.AsString              := Itens[I].Excecao;
            tmpCadastroTabela.AsInteger         := Integer(Itens[I].Tabela);
            tmpCadastroAliqFedNacional.AsFloat  := Itens[I].FederalNacional;
            tmpCadastroAliqFedImportado.AsFloat := Itens[I].FederalImportado;
            tmpCadastroAliqEstadual.AsFloat     := Itens[I].Estadual;
            tmpCadastroAliqMunicipal.AsFloat    := Itens[I].Municipal;
            tmpCadastro.Post;

            prgImportacao.Position := I + 1;
            Application.ProcessMessages;
          end;
        finally
          tmpCadastro.First;
          tmpCadastro.EnableControls;
          lblInformacaoImportacao.Visible := False;

          lblQtdeItem.Caption    := FormatFloat(',0', tmpCadastro.RecordCount);
          btnConfirmar.Enabled   := (tmpCadastro.RecordCount > 0);
          prgImportacao.Position := 0;
          prgImportacao.Max      := tmpCadastro.RecordCount;
          prgImportacao.Visible  := True;
        end;
      end;
    end;
end;

procedure TfrmGeTabelaIBPTImportar.FormCreate(Sender: TObject);
var
  iServidorAgil : Integer;
begin
(*
  IMR - 11/12/2026 :
    Servidor drhtransparencia.com.br substituído por gestaoagil.online (HTTPS),
    que passa a ser a opção padrão de download da tabela IBPT.
    Removida a opção do servidor homeautomacao.com (desativado).
*)
  inherited;
  with edURL do
  begin
    Items.Clear;
    Items.Add(Format(DOWNLOAD_URL_GOOGLE_DRIVE,  [DOWNLOAD_IDFILE_TABELA_IBPT]));
    //Items.Add(DOWNLOAD_URL_HOME_AUTOMACAO_DOWNLOAD + DOWNLOAD_NMFILE_TABELA_IBPT);
    //Items.Add(DOWNLOAD_URL_GERASYS_TI_DRH_DOWNLOAD + DOWNLOAD_NMFILE_TABELA_IBPT);
    iServidorAgil := Items.Add('https://' + DOWNLOAD_URL_GESTAO_AGIL_DOWNLOAD + DOWNLOAD_NMFILE_TABELA_IBPT);
    Items.Add(Format(DOWNLOAD_URL_COMPANY,       [DOWNLOAD_NMFILE_TABELA_IBPT]));

    //ItemIndex := Items.Count - 1;
    ItemIndex := iServidorAgil;
  end;
end;

function TfrmGeTabelaIBPTImportar.GravarRegistros: Boolean;
var
  I : Integer;
begin
(*
  IMR - 07/01/2016 :
    Desativar todos os códigos NCM e ativar somente os códigos atualizados pelo
    novo arquivo NCM.
*)
  if (tmpCadastro.RecordCount = 0) then
    Exit;

  Screen.Cursor := crSQLWait;
  try
    I := 0;
    btnConfirmar.Enabled := False;

    ExecuteScriptSQL('Update SYS_IBPT Set ativo = 0 where ativo = 1');

    tmpCadastro.First;
    while not tmpCadastro.Eof do
    begin
      with qryTabelaIBPT do
      begin
        Close;
        ParamByName('ncm_ibpt').AsString := tmpCadastroNCM.AsString;
        ParamByName('ex_ibpt').AsString  := IntToStr(StrToIntDef(Trim(tmpCadastroEx.AsString), 0));
        Open;

        if IsEmpty then
          Append
        else
          Edit;

        qryTabelaIBPTNCM_IBPT.AsString       := tmpCadastroNCM.AsString;
        qryTabelaIBPTEX_IBPT.AsString        := IntToStr(StrToIntDef(Trim(tmpCadastroEx.AsString), 0));
        qryTabelaIBPTTABELA_IBPT.AsString    := IntToStr(StrToIntDef(Trim(tmpCadastroTabela.AsString), 0));
        qryTabelaIBPTDESCRICAO_IBPT.AsString := tmpCadastroDescricao.AsString;
        qryTabelaIBPTATIVO.AsInteger         := 1;
        qryTabelaIBPTALIQNACIONAL_IBPT.AsCurrency      := tmpCadastroAliqFedNacional.AsCurrency;
        qryTabelaIBPTALIQINTERNACIONAL_IBPT.AsCurrency := tmpCadastroAliqFedImportado.AsCurrency;
        qryTabelaIBPTALIQESTADUAL_IBPT.AsCurrency      := tmpCadastroAliqEstadual.AsCurrency;
        qryTabelaIBPTALIQMUNICIPAL_IBPT.AsCurrency     := tmpCadastroAliqMunicipal.AsCurrency;

        Post;
        ApplyUpdates;
      end;

      prgImportacao.Position := I + 1;
      tmpCadastro.Next;
      Inc(I);
    end;

    CommitTransaction;
  finally
    btnConfirmar.Enabled := True;
    Screen.Cursor        := crDefault;
    Result := (I > 0);
  end;
end;

procedure TfrmGeTabelaIBPTImportar.RegistrarRotinaSistema;
begin
  ;
end;

end.
