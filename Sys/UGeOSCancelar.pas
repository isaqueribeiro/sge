unit UGeOSCancelar;

interface

uses
  UGrPadrao,

  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, DB, ExtCtrls, StdCtrls,
  Mask, DBCtrls, Buttons, cxGraphics, cxLookAndFeels, cxLookAndFeelPainters,
  Vcl.Menus, dxSkinsCore, dxSkinMcSkin, dxSkinOffice2013DarkGray,
  dxSkinOffice2013LightGray, dxSkinOffice2013White, cxButtons,

  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.Stan.Error,
  FireDAC.DatS, FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Stan.Async,
  FireDAC.DApt, FireDAC.Comp.DataSet, FireDAC.Comp.Client;

type
  TfrmGeOSCancelar = class(TfrmGrPadrao)
    cdsOS: TFDQuery;
    dtsOS: TDataSource;
    GrpBxControle: TGroupBox;
    lblCodigo: TLabel;
    lblCliente: TLabel;
    lblNFSe: TLabel;
    lblDataEmissao: TLabel;
    lblHoraEmissao: TLabel;
    dbCodigo: TDBEdit;
    dbCliente: TDBEdit;
    dbNFSe: TDBEdit;
    dbDataEmissao: TDBEdit;
    dbHoraEmissao: TDBEdit;
    Bevel1: TBevel;
    GrpBxImposto: TGroupBox;
    Bevel2: TBevel;
    lblCancelUsuario: TLabel;
    lblCancelDataHora: TLabel;
    lblMotivo: TLabel;
    dbMotivo: TMemo;
    dbCancelUsuario: TEdit;
    dbCancelDataHora: TEdit;
    lblInforme: TLabel;
    btnCancelar: TcxButton;
    btFechar: TcxButton;
    procedure btFecharClick(Sender: TObject);
    procedure btnCancelarClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure dbMotivoKeyPress(Sender: TObject; var Key: Char);
  private
    { Private declarations }
  public
    { Public declarations }
    procedure RegistrarRotinaSistema; override;
  end;

(*
  Tabelas:
  - TBOS
  - TBCLIENTE

  Views:
  - VW_STATUS_OS

  Procedures:

*)

  function CancelarOS(const AOwer : TComponent; pAno : Smallint; pNumero : Integer) : Boolean;

implementation

uses
  UDMBusiness, UDMNFe, UFuncoes;

{$R *.dfm}

function CancelarOS(const AOwer : TComponent; pAno : Smallint; pNumero : Integer) : Boolean;
var
  AForm : TfrmGeOSCancelar;
begin
  AForm := TfrmGeOSCancelar.Create(AOwer);
  try
    with AForm do
    begin
      cdsOS.Close;
      cdsOS.ParamByName('ano').AsSmallInt := pAno;
      cdsOS.ParamByName('num').AsInteger := pNumero;
      cdsOS.Open;

      dbCancelUsuario.Text  := GetUserApp;
      dbCancelDataHora.Text := FormatDateTime('dd/mm/yyyy hh:mm:ss', Now);

      Result := (ShowModal = mrOk);
    end;
  finally
    AForm.Free;
  end;
end;

procedure TfrmGeOSCancelar.btFecharClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

{*
procedure TfrmGeOSCancelar.btnCancelarClick(Sender: TObject);
var
  sMsg : String;
  Cont : Boolean;
begin
  if ( cdsOS.IsEmpty ) then
    Exit;

  if ( Trim(dbMotivo.Lines.Text) = EmptyStr ) then
  begin
    ShowWarning('Favor informar o motivo de cancelamento da Ordem de Serviço');
    dbMotivo.SetFocus;
  end
  else
  if ( Length(Trim(dbMotivo.Lines.Text)) < 15 ) then
  begin
    ShowWarning('Motivo de cancelamento da Ordem de Serviço deve possuir 15 caracteres no mínimo.');
    dbMotivo.SetFocus;
  end
  else
  begin
    if ( cdsOSSTATUS.AsInteger = STATUS_OS_NFS ) then
      sMsg := 'Esta Ordem de Serviço possui Nota Fiscal Emitida e ao cancelar este registro a NFS-e será cancelada.'#13#13'Confirma o cancelamento da Ordem de Serviço?'
    else
      sMsg := 'Confirma o cancelamento da Ordem de Serviço?';

    Cont := ShowConfirm(sMsg);

    if ( Cont ) then
      if ( cdsOSSTATUS.AsInteger = STATUS_OS_NFS ) then
      begin
        if not GetConectedInternet then
        begin
          ShowWarning('Estação de trabalho sem acesso a Internet!');
          Exit;
        end;

        if not GetEstacaoEmitiNFSe then
        begin
          ShowWarning('Estação de trabalho não habilitada para cancelar Ordem de Serviço/NFSe!');
          Exit;
        end;

        if not DMNFe.GetValidadeCertificado(cdsOSEMPRESA.AsString) then
          Exit;

        //lblInforme.Caption := 'Cancelando NFS-e junto a SEFA do Município. Aguarde . . . ';
        //Application.ProcessMessages;
        //
        //Cont := DMNFe.CancelarNFSeACBr( cdsVendaCODEMP.AsString, cdsVendaCODCLIENTE.AsInteger,
        //        cdsVendaANO.AsInteger, cdsVendaCODCONTROL.AsInteger, UpperCase(Trim(dbMotivo.Lines.Text)) );
      end;

    if ( Cont ) then
      with cdsOS do
      begin
        Edit;

        cdsOSSTATUS.Value          := STATUS_OS_CAN;
        cdsOSCANCEL_DATAHORA.Value := StrToDateTime( Trim(dbCancelDataHora.Text) );
        cdsOSCANCEL_USUARIO.Value  := UpperCase( Trim(dbCancelUsuario.Text) );
        cdsOSCANCEL_MOTIVO.Value   := UpperCase( Trim(dbMotivo.Lines.Text) );

        Post;
        ApplyUpdates;
        CommitTransaction;

        ModalResult := mrOk;
      end;
  end;
end;
*}

(*
  IMR - 11/12/2026 :
    O "cdsOS" era um TIBDataSet sem conexão ("Database not assigned"). Passou a
    ser um TFDQuery só de consulta (campos dinâmicos) e o cancelamento é gravado
    com um UPDATE direto em TBOS (os mesmos 4 campos que o TIBUpdateSQL alterava).
*)
procedure TfrmGeOSCancelar.btnCancelarClick(Sender: TObject);
var
  sMsg : String;
  Cont : Boolean;
begin
  if ( cdsOS.IsEmpty ) then
    Exit;

  if ( Trim(dbMotivo.Lines.Text) = EmptyStr ) then
  begin
    ShowWarning('Favor informar o motivo de cancelamento da Ordem de Serviço');
    dbMotivo.SetFocus;
  end
  else
  if ( Length(Trim(dbMotivo.Lines.Text)) < 15 ) then
  begin
    ShowWarning('Motivo de cancelamento da Ordem de Serviço deve possuir 15 caracteres no mínimo.');
    dbMotivo.SetFocus;
  end
  else
  begin
    if ( cdsOS.FieldByName('STATUS').AsInteger = STATUS_OS_NFS ) then
      sMsg := 'Esta Ordem de Serviço possui Nota Fiscal Emitida e ao cancelar este registro a NFS-e será cancelada.'#13#13'Confirma o cancelamento da Ordem de Serviço?'
    else
      sMsg := 'Confirma o cancelamento da Ordem de Serviço?';

    Cont := ShowConfirm(sMsg);

    if ( Cont ) then
      if ( cdsOS.FieldByName('STATUS').AsInteger = STATUS_OS_NFS ) then
      begin
        if not GetConectedInternet then
        begin
          ShowWarning('Estação de trabalho sem acesso a Internet!');
          Exit;
        end;

        if not GetEstacaoEmitiNFSe then
        begin
          ShowWarning('Estação de trabalho não habilitada para cancelar Ordem de Serviço/NFSe!');
          Exit;
        end;

        if not DMNFe.GetValidadeCertificado(cdsOS.FieldByName('EMPRESA').AsString) then
          Exit;

        //lblInforme.Caption := 'Cancelando NFS-e junto a SEFA do Município. Aguarde . . . ';
        //Application.ProcessMessages;
        //
        //Cont := DMNFe.CancelarNFSeACBr( cdsVendaCODEMP.AsString, cdsVendaCODCLIENTE.AsInteger,
        //        cdsVendaANO.AsInteger, cdsVendaCODCONTROL.AsInteger, UpperCase(Trim(dbMotivo.Lines.Text)) );
      end;

    if ( Cont ) then
    begin
      DMBusiness.fdConexao.ExecSQL(
        'Update TBOS Set ' +
        '    STATUS          = :status ' +
        '  , CANCEL_DATAHORA = :cancel_datahora ' +
        '  , CANCEL_USUARIO  = :cancel_usuario ' +
        '  , CANCEL_MOTIVO   = :cancel_motivo ' +
        'where ANO      = :ano ' +
        '  and CONTROLE = :controle',
        [ STATUS_OS_CAN
        , StrToDateTime( Trim(dbCancelDataHora.Text) )
        , UpperCase( Trim(dbCancelUsuario.Text) )
        , UpperCase( Trim(dbMotivo.Lines.Text) )
        , cdsOS.FieldByName('ANO').AsInteger
        , cdsOS.FieldByName('CONTROLE').AsInteger ]);

      CommitTransaction;

      ModalResult := mrOk;
    end;
  end;
end;

procedure TfrmGeOSCancelar.FormCreate(Sender: TObject);
begin
  inherited;
  lblInforme.Caption := EmptyStr;
end;

procedure TfrmGeOSCancelar.dbMotivoKeyPress(Sender: TObject;
  var Key: Char);
begin
  // Procedimento para bloquear caracteres especiais
  if (Ord(Key) >= 192) then
  begin
    Key := #0;
    Abort;
  end;
end;

procedure TfrmGeOSCancelar.RegistrarRotinaSistema;
begin
  ;
end;

end.
