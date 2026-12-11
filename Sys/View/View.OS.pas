unit View.OS;

(*
  IMR - 11/12/2026 :
    Criação da unit a partir de "Sys/UGeOS.pas" (Controle de OS - Ordens de
    Serviços), que fica descontinuada e mantém a versão anterior das rotinas.

    A tela antiga usava componentes IBX (TIBDataSet/TIBUpdateSQL) sem conexão,
    pois o "DMBusiness" passou a ter apenas a conexão FireDAC, e não abria
    ("Database not assigned"). Esta versão segue o padrão MVC de "View.Entrada":
    - herda de "TViewPadraoCadastro";
    - OS e detalhes (equipamentos, formas de pagamento, serviços, produtos,
      técnicos, títulos e eventos) são acessados pelos controllers/DAOs de
      "SGE.Controller.OS" e "SGE.Model.DAO.OS";
    - os campos persistentes deram lugar aos acessores "CampoOS(...)",
      "CampoServico(...)" etc.;
    - "ApplyUpdates" dos datasets passou a "GravarAlteracoes(...)";
    - os eventos dos datasets são ligados no "FormCreate".

  IMR - 11/12/2026 :
    Correção do "Access violation ... Read of address 00000040" ao abrir a tela:
    no "FormCreate", ligar o "dtsOSTecnicos" (dataset já aberto pelo DAO) dispara
    o "dtsOSTecnicosStateChange", que lia "CampoOS(...)" antes de o
    "DtSrcTabela.DataSet" ser atribuído pela "TViewPadraoCadastro". O evento passou
    a consultar a OS só com a tabela principal ligada e aberta.

  IMR - 11/12/2026 :
    Inclusão de OS: o "AutoEdit" dos detalhes é recalculado depois de preencher
    ANO/CONTROLE ("btbtnIncluirClick"); antes os botões de serviço, produto e
    evento ficavam desabilitados na OS nova.
*)

interface

uses
  UConstantesDGE,
  UGrPadrao,
  View.Memo,
  View.PadraoCadastro,
  View.Produto,
  SGE.Controller.Interfaces,
  Interacao.Tabela,
  Controller.Tabela,

  Windows, Messages, SysUtils, StrUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, ImgList, DB,
  Mask, DBCtrls, StdCtrls, Buttons, ExtCtrls, Grids, DBGrids, ComCtrls,
  ToolWin, JvExMask, JvToolEdit, System.ImageList,
  JvDBControls, Menus, cxGraphics, cxLookAndFeels,
  cxLookAndFeelPainters, cxButtons, Datasnap.DBClient, Datasnap.Provider,

  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.Stan.Error,
  FireDAC.DatS, FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Stan.Async,
  FireDAC.DApt, FireDAC.Comp.DataSet, FireDAC.Comp.Client,

  dxSkinsCore, dxSkinMcSkin, dxSkinOffice2007Green, dxSkinOffice2010Black, dxSkinOffice2010Blue,
  dxSkinOffice2010Silver, dxSkinOffice2013DarkGray, dxSkinOffice2013LightGray, dxSkinOffice2013White,
  dxSkinOffice2016Colorful, dxSkinOffice2016Dark, dxSkinVisualStudio2013Blue, dxSkinVisualStudio2013Dark,
  dxSkinVisualStudio2013Light, cxImageList, dxSkinOffice2019Black, dxSkinOffice2019Colorful, dxSkinOffice2019DarkGray,
  dxSkinOffice2019White, dxSkinsDefaultPainters;

type
  TViewOS = class(TViewPadraoCadastro)
    lblData: TLabel;
    RdgStatusOS: TRadioGroup;
    lblDataHora: TLabel;
    dbDataHora: TDBEdit;
    dbEmpresa: TDBLookupComboBox;
    lblEmpresa: TLabel;
    lblCliente: TLabel;
    dtsEmpresa: TDataSource;
    lblSerieNFSe: TLabel;
    dbSerieNFSe: TDBEdit;
    dbNumeroNFSe: TDBEdit;
    lblNumeroNFSe: TLabel;
    dbDataEmissaoNFSe: TDBEdit;
    lblDataEmissaoNFSe: TLabel;
    lblCnae: TLabel;
    dtsVendedorTecnico: TDataSource;
    lblTecnicoPrincipal: TLabel;
    dbTecnicoPrincipal: TDBLookupComboBox;
    lblUsuario: TLabel;
    dbUsuario: TDBEdit;
    lblNCM: TLabel;
    lblDataEmissao: TLabel;
    dbDataEmissao: TJvDBDateEdit;
    Label1: TLabel;
    dbDataPrevisao: TJvDBDateEdit;
    lblStatus: TLabel;
    dbStatus: TDBEdit;
    pgcServicoDetalhe: TPageControl;
    TbsServicoARealizar: TTabSheet;
    TbsEquipamento: TTabSheet;
    Bevel5: TBevel;
    pgcServicoFinalizar: TPageControl;
    TbsRecebimento: TTabSheet;
    TbsTitulo: TTabSheet;
    TbsEvento: TTabSheet;
    TbsLocalRealizacao: TTabSheet;
    TbsNFSe: TTabSheet;
    pnlRelatoSolicitacao: TPanel;
    lblRelatoSolicitacao: TLabel;
    Bevel15: TBevel;
    dbRelatoSolicitacao: TDBMemo;
    Bevel6: TBevel;
    pgcServicoProduto: TPageControl;
    TbsServico: TTabSheet;
    TbsProduto: TTabSheet;
    pnlObservacao: TPanel;
    lblObservacao: TLabel;
    Bevel7: TBevel;
    Bevel9: TBevel;
    dbObservacao: TDBMemo;
    pnlFormaPagto: TPanel;
    lblFormaPagto: TLabel;
    lblCondicaoPagto: TLabel;
    Label2: TLabel;
    dbgFormaPagto: TDBGrid;
    pnlValoresTotais: TPanel;
    lblValorTotalServico: TLabel;
    lblValorTotalProduto: TLabel;
    lblValorTotalBruto: TLabel;
    lblValorTotalDescontos: TLabel;
    lblValorTotalLiquido: TLabel;
    btnValorTotalAtualizar: TSpeedButton;
    dbValorTotalServico: TDBEdit;
    dbValorTotalProduto: TDBEdit;
    dbValorTotalBruto: TDBEdit;
    dbValorTotalDescontos: TDBEdit;
    dbValorTotalLiquido: TDBEdit;
    GrpBxDadosEquipamento: TGroupBox;
    lblEquipamentoMarca: TLabel;
    Bevel10: TBevel;
    dbEquipamentoMarca: TDBEdit;
    pnlBotoesEquipamento: TPanel;
    BtnEquipamentoInserir: TBitBtn;
    BtnEquipamentoEditar: TBitBtn;
    BtnEquipamentoExcluir: TBitBtn;
    BtnEquipamentoSalvar: TBitBtn;
    dtsOSEquipamentos: TDataSource;
    lblEquipamentoModelo: TLabel;
    dbEquipamentoModelo: TDBEdit;
    lblEquimanetoDescricao: TLabel;
    lblEquipamentoTipo: TLabel;
    dbEquipamentoTipo: TDBEdit;
    lblEquipamentoReferencia: TLabel;
    dbEquipamentoReferencia: TDBEdit;
    dbEquipamentoSerial: TDBEdit;
    lblEquipamentoSerial: TLabel;
    lblEquipamentoObservacao: TLabel;
    dbEquipamentoObservacao: TDBMemo;
    Bevel11: TBevel;
    dbgEquipamentos: TDBGrid;
    pnlEquipamentoEntrega: TPanel;
    GrpBxEquipamentoEntrega: TGroupBox;
    lblEquipamentoDataEntrega: TLabel;
    dbEquipamentoDataEntrega: TJvDBDateEdit;
    lblEquipamentoHoraEntrega: TLabel;
    dbEquipamentoHoraEntrega: TDBEdit;
    lblEquipamentoTecnicoEntrega: TLabel;
    dbEquipamentoTecnicoEntrega: TDBLookupComboBox;
    lblEquipamentoEstadoEntrega: TLabel;
    dbEquipamentoEstadoEntrega: TDBMemo;
    dbDadosEntrega: TDBMemo;
    dtsFormaPagto: TDataSource;
    dtsCondicaoPagto: TDataSource;
    dtsOSFormaPagto: TDataSource;
    dtsOSServicos: TDataSource;
    GrpBxDadosServico: TGroupBox;
    lblServico: TLabel;
    lblServicoQuantidade: TLabel;
    lblServicoValorUnit: TLabel;
    lblServicoDesconto: TLabel;
    lblServicoTotalLiquido: TLabel;
    lblServicoAliquota: TLabel;
    Bevel12: TBevel;
    lblServicoTotalDesconto: TLabel;
    dbServicoNome: TDBEdit;
    dbServicoQuantidade: TDBEdit;
    dbServicoValorUnit: TDBEdit;
    dbServicoDesconto: TDBEdit;
    dbServicoTotalLiquido: TDBEdit;
    dbServicoAliquota: TDBEdit;
    pnlBotoesServico: TPanel;
    BtnServicoInserir: TBitBtn;
    BtnServicoEditar: TBitBtn;
    BtnServicoExcluir: TBitBtn;
    BtnServicoSalvar: TBitBtn;
    Bevel13: TBevel;
    dbgServicos: TDBGrid;
    dbServicoAprovado: TDBCheckBox;
    lblServicoValorFinal: TLabel;
    dbServicoValorFinal: TDBEdit;
    lblServicoUnidade: TLabel;
    dbServicoUnidade: TDBEdit;
    dtsOSProdutos: TDataSource;
    GrpBxDadosProduto: TGroupBox;
    lblProduto: TLabel;
    lblProdutoQuantidade: TLabel;
    lblProdutoValorUnit: TLabel;
    lblProdutoDesconto: TLabel;
    lblProdutoTotalLiquido: TLabel;
    lblProdutoAliquota: TLabel;
    Bevel14: TBevel;
    lblProdutoTotalDesconto: TLabel;
    lblProdutoValorFinal: TLabel;
    lblProdutoUnidade: TLabel;
    dbProdutoNome: TDBEdit;
    dbProdutoQuantidade: TDBEdit;
    dbProdutoValorUnit: TDBEdit;
    dbProdutoDesconto: TDBEdit;
    dbProdutoTotalLiquido: TDBEdit;
    dbProdutoAliquota: TDBEdit;
    pnlBotoesProduto: TPanel;
    BtnProdutoInserir: TBitBtn;
    BtnProdutoEditar: TBitBtn;
    BtnProdutoExcluir: TBitBtn;
    BtnProdutoSalvar: TBitBtn;
    dbProdutoAprovado: TDBCheckBox;
    dbProdutoValorFinal: TDBEdit;
    dbProdutoUnidade: TDBEdit;
    Bevel16: TBevel;
    dbgProdutos: TDBGrid;
    TbsTecnico: TTabSheet;
    GrpBxDadosTecnico: TGroupBox;
    lblTecnico: TLabel;
    lblTecnicoTipoComissao: TLabel;
    Bevel17: TBevel;
    pnlBotoesTecnico: TPanel;
    BtnTecnicoInserir: TBitBtn;
    BtnTecnicoEditar: TBitBtn;
    BtnTecnicoExcluir: TBitBtn;
    BtnTecnicoSalvar: TBitBtn;
    Bevel18: TBevel;
    dtsOSTecnicos: TDataSource;
    dbTecnico: TDBLookupComboBox;
    dbTecnicoTipoComissao: TDBLookupComboBox;
    lblTecnicoPercentualComissao: TLabel;
    dbTecnicoPercentualComissao: TDBEdit;
    dtsTipoComissao: TDataSource;
    lblTecnicoValorComissao: TLabel;
    dbTecnicoValorComissao: TDBEdit;
    dbgTecnicos: TDBGrid;
    Bevel19: TBevel;
    pnlBotoesTitulo: TPanel;
    btnRegerarTitulo: TBitBtn;
    btnGerarBoleto: TBitBtn;
    btnTituloEditar: TBitBtn;
    btnTituloExcluir: TBitBtn;
    btnTituloQuitar: TBitBtn;
    Bevel20: TBevel;
    dtsTitulos: TDataSource;
    dbgTitulos: TDBGrid;
    Bevel21: TBevel;
    ppControleOS: TPopupMenu;
    mnFinalizarEdicao: TMenuItem;
    mnIniciarAvaliacao: TMenuItem;
    mnLancarParecer: TMenuItem;
    N1: TMenuItem;
    mnAprovarOS: TMenuItem;
    mnLancarAtendimento: TMenuItem;
    mnFinalizarOS: TMenuItem;
    N2: TMenuItem;
    mnFaturarOS: TMenuItem;
    dtsOSEventos: TDataSource;
    GrpBxDadosEvento: TGroupBox;
    lblEventoUsuario: TLabel;
    Bevel23: TBevel;
    lblEventoCadastro: TLabel;
    lblEventoHistorico: TLabel;
    dbEventoUsuario: TDBEdit;
    pnlBotoesEvento: TPanel;
    BtnEventoInserir: TBitBtn;
    BtnEventoEditar: TBitBtn;
    BtnEventoCancelar: TBitBtn;
    BtnEventoSalvar: TBitBtn;
    dbEventoCadastro: TDBEdit;
    dbEventoHistorico: TDBMemo;
    lblEventoData: TLabel;
    dbEventoData: TJvDBDateEdit;
    lblEventoTecnico: TLabel;
    dbEventoTecnico: TDBLookupComboBox;
    lblEventoDescricao: TLabel;
    dbEventoDescricao: TDBEdit;
    dbEventoImprimir: TDBCheckBox;
    Bevel24: TBevel;
    dbgEventos: TDBGrid;
    ppImprimir: TPopupMenu;
    nmImprimirOrcamento: TMenuItem;
    nmGerarImprimirBoletos: TMenuItem;
    nmImprimirOS: TMenuItem;
    BtnEquipamentoDevolver: TBitBtn;
    pnlLegendas: TPanel;
    Label3: TLabel;
    bvlLegendas: TBevel;
    shpOSEmEdicao: TShape;
    lblStatusOSEdicao: TLabel;
    shpOSAberta: TShape;
    lblStatusOSAberta: TLabel;
    shpOSAvaliacao: TShape;
    lblStatusOSAvaliacao: TLabel;
    shpOSParecer: TShape;
    lblStatusOSParecer: TLabel;
    shpOSAprovada: TShape;
    lblStatusOSAprovada: TLabel;
    shpOSAtendimento: TShape;
    lblStatusOSAtendimento: TLabel;
    shpOSFinalizada: TShape;
    lblStatusOSFinalizada: TLabel;
    shpOSFaturada: TShape;
    lblStatusOSFaturada: TLabel;
    shpOSNFSeEmitida: TShape;
    lblStatusOSNFS: TLabel;
    shpOSCancelada: TShape;
    lblStatusOSCancelada: TLabel;
    BtnTecnicoAtualizarComissao: TBitBtn;
    BtnProdutoAprovar: TBitBtn;
    BtnServicoAprovar: TBitBtn;
    btnFecharLegenda: TSpeedButton;
    ppCorrigirDadosGerais: TPopupMenu;
    mnpCorrigirEnderecoEntrega: TMenuItem;
    lblValorTotalLiquidoOS: TLabel;
    dbValorTotalLiquidoOS: TDBEdit;
    dtsTotalTitulosAbertos: TDataSource;
    N3: TMenuItem;
    dbCnae: TJvDBComboEdit;
    dbNCM: TJvDBComboEdit;
    dbServico: TJvDBComboEdit;
    dbServicoTotalDesconto: TJvDBComboEdit;
    dbProduto: TJvDBComboEdit;
    dbProdutoTotalDesconto: TJvDBComboEdit;
    dbCliente: TJvDBComboEdit;
    dbEquimanetoDescricao: TJvDBComboEdit;
    btnConsultarServico: TcxButton;
    btbtnControleOS: TcxButton;
    btbtnGerarNFSe: TcxButton;
    btbtnCancelarOS: TcxButton;
    Bevel22: TBevel;
    fdQryServicoProduto: TFDQuery;
    fdQryTotalTitulosAbertos: TFDQuery;
    fdQryTotalTitulosAbertosVALOR_LIMITE: TBCDField;
    fdQryTotalTitulosAbertosVALOR_COMPRAS_ABERTAS: TBCDField;
    fdQryTotalTitulosAbertosVALOR_LIMITE_DISPONIVEL: TBCDField;
    imgOS: TcxImageList;
    fdQryEmpresa: TFDQuery;
    fdQryVendedorTecnico: TFDQuery;
    fdQryTipoComissao: TFDQuery;
    fdQryFormaPagto: TFDQuery;
    dtpFormaPagto: TDataSetProvider;
    cdsFormaPagto: TClientDataSet;
    fdQryCondicaoPagto: TFDQuery;
    dtpCondicaoPagto: TDataSetProvider;
    cdsCondicaoPagto: TClientDataSet;
    fdStpGerarTitulos: TFDStoredProc;
    e1Data: TJvDateEdit;
    e2Data: TJvDateEdit;
    lblOSAberta: TLabel;
    lblOSCancelada: TLabel;
    lblOSAtrasada: TLabel;
    procedure FiltrarTecnicosChange(Sender: TObject);
    procedure OpcoesImprimirClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure btbtnIncluirClick(Sender: TObject);
    procedure ControlEditExit(Sender: TObject);
    procedure DtSrcTabelaStateChange(Sender: TObject);
    procedure btbtnExcluirClick(Sender: TObject);
    procedure btbtnSalvarClick(Sender: TObject);
    procedure pgcGuiasChange(Sender: TObject);
    procedure btbtnAlterarClick(Sender: TObject);
    procedure btbtnCancelarClick(Sender: TObject);
    procedure dbServicoTotalDescontoButtonClick(Sender: TObject);
    procedure dbProdutoTotalDescontoButtonClick(Sender: TObject);
    procedure btnFiltrarClick(Sender: TObject);
    procedure btnConsultarServicoClick(Sender: TObject);
    procedure btbtnControleOSClick(Sender: TObject);
    procedure dbgTitulosKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure dbgFormaPagtoEnter(Sender: TObject);
    procedure dbgFormaPagtoKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure btbtnListaClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure dtsOSEquipamentosStateChange(Sender: TObject);
    procedure dtsOSServicosStateChange(Sender: TObject);
    procedure dtsOSProdutosStateChange(Sender: TObject);
    procedure dtsOSTecnicosStateChange(Sender: TObject);
    procedure dtsOSEventosStateChange(Sender: TObject);
    procedure BtnEquipamentoInserirClick(Sender: TObject);
    procedure BtnEquipamentoEditarClick(Sender: TObject);
    procedure BtnEquipamentoExcluirClick(Sender: TObject);
    procedure BtnEquipamentoSalvarClick(Sender: TObject);
    procedure BtnEquipamentoDevolverClick(Sender: TObject);
    procedure dbEquimanetoDescricaoButtonClick(Sender: TObject);
    procedure dbClienteButtonClick(Sender: TObject);
    procedure BtnServicoInserirClick(Sender: TObject);
    procedure BtnServicoEditarClick(Sender: TObject);
    procedure BtnServicoExcluirClick(Sender: TObject);
    procedure BtnServicoSalvarClick(Sender: TObject);
    procedure dbServicoButtonClick(Sender: TObject);
    procedure BtnProdutoInserirClick(Sender: TObject);
    procedure BtnProdutoEditarClick(Sender: TObject);
    procedure BtnProdutoExcluirClick(Sender: TObject);
    procedure BtnProdutoSalvarClick(Sender: TObject);
    procedure BtnTecnicoInserirClick(Sender: TObject);
    procedure BtnTecnicoEditarClick(Sender: TObject);
    procedure BtnTecnicoExcluirClick(Sender: TObject);
    procedure BtnTecnicoSalvarClick(Sender: TObject);
    procedure dtsOSTecnicosDataChange(Sender: TObject; Field: TField);
    procedure BtnTecnicoAtualizarComissaoClick(Sender: TObject);
    procedure mnFinalizarEdicaoClick(Sender: TObject);
    procedure dbgEventosKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure FormKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure BtnEventoInserirClick(Sender: TObject);
    procedure BtnEventoEditarClick(Sender: TObject);
    procedure BtnEventoCancelarClick(Sender: TObject);
    procedure BtnEventoSalvarClick(Sender: TObject);
    procedure mnIniciarAvaliacaoClick(Sender: TObject);
    procedure dbgDadosDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure mnLancarParecerClick(Sender: TObject);
    procedure dbProdutoButtonClick(Sender: TObject);
    procedure mnAprovarOSClick(Sender: TObject);
    procedure BtnServicoAprovarClick(Sender: TObject);
    procedure BtnProdutoAprovarClick(Sender: TObject);
    procedure dbgDadosTitleClick(Column: TColumn);
    procedure btnFecharLegendaClick(Sender: TObject);
    procedure mnLancarAtendimentoClick(Sender: TObject);
    procedure mnFinalizarOSClick(Sender: TObject);
    procedure btnRegerarTituloClick(Sender: TObject);
    procedure btnGerarBoletoClick(Sender: TObject);
    procedure mnpCorrigirEnderecoEntregaClick(Sender: TObject);
    procedure mnFaturarOSClick(Sender: TObject);
    procedure btbtnCancelarOSClick(Sender: TObject);
    procedure dbCnaeButtonClick(Sender: TObject);
    procedure dbNCMButtonClick(Sender: TObject);
    procedure nmImprimirOrcamentoClick(Sender: TObject);
    procedure btnTituloEditarClick(Sender: TObject);
    procedure nmImprimirOSClick(Sender: TObject);
    procedure nmGerarImprimirBoletosClick(Sender: TObject);
  private
    { Private declarations }
    sGeneratorName : String;
    fDataAtual     : TDateTime;

    // Eventos dos DataSets (antes ligados aos componentes IBX no DFM)
    procedure DataSetOSAfterCancel(DataSet: TDataSet);
    procedure DataSetOSAfterScroll(DataSet: TDataSet);
    procedure DataSetOSNewRecord(DataSet: TDataSet);
    procedure DataSetEquipamentosAfterScroll(DataSet: TDataSet);
    procedure DataSetEquipamentosNewRecord(DataSet: TDataSet);
    procedure DataSetFormaPagtoBeforePost(DataSet: TDataSet);
    procedure DataSetFormaPagtoNewRecord(DataSet: TDataSet);
    procedure DataSetServicosNewRecord(DataSet: TDataSet);
    procedure DataSetProdutosNewRecord(DataSet: TDataSet);
    procedure DataSetTecnicosNewRecord(DataSet: TDataSet);
    procedure DataSetEventosNewRecord(DataSet: TDataSet);

    // Acesso aos campos (antes campos persistentes dos componentes IBX)
    function CampoOS(const aFieldName : String) : TField;
    function CampoEquipamento(const aFieldName : String) : TField;
    function CampoFormaPagto(const aFieldName : String) : TField;
    function CampoServico(const aFieldName : String) : TField;
    function CampoProduto(const aFieldName : String) : TField;
    function CampoTecnico(const aFieldName : String) : TField;
    function CampoTitulo(const aFieldName : String) : TField;
    function CampoEvento(const aFieldName : String) : TField;

    function Controller : IControllerOS;
    procedure GravarAlteracoes(const aController : IControllerCustom);
    procedure FecharAbrirOS;

    procedure AbrirTabelaEquipamentos(const aAno : Smallint; const aControle : Integer);
    procedure AbrirTabelaFormasPagto(const aAno : Smallint; const aControle : Integer);
    procedure AbrirTabelaServicos(const aAno : Smallint; const aControle : Integer);
    procedure AbrirTabelaProdutos(const aAno : Smallint; const aControle : Integer);
    procedure AbrirTabelaTecnicos(const aAno : Smallint; const aControle : Integer);
    procedure AbrirTabelaTitulos(const aAno : Smallint; const aControle : Integer);
    procedure AbrirTabelaEventos(const aAno : Smallint; const aControle : Integer);
    procedure AbrirNotaFiscalServico(const Empresa : String; const aAnoOS : Smallint; const aControleOS : Integer); virtual; abstract;
    procedure GerarTitulos(const aAno : Smallint; const aControle : Integer);

    procedure CarregarDadosEmpresa(const pEmpresa, pTituloRelatorio : String);
    procedure CarregarDadosServicoProduto(const pDataSet : TDataSet;
      pCodigo : String; pTipo : TAliquota; const ApenasValidar : Boolean = FALSE);

    procedure RegistrarNovaRotinaSistema;
    procedure HabilitarDesabilitar_Btns;
    procedure GetTitulosAbertos(pCliente : Integer);
    procedure PosicionarGuias;
    procedure RecarregarRegistro;
    procedure ZerarFormaPagto;
    procedure CalcularValorComissao;
    procedure GravarEventoAutomatico(pTitulo, pEvento : String; const pImprimir : Boolean);

    function GetRotinaInserirServicosID : String;
    function GetRotinaInserirProdutosID : String;
    function GetRotinaInserirTecnicosID : String;
    function GetRotinaInserirEventosID : String;
    function GetRotinaFinalizarEdicaoID : String;
    function GetRotinaIniciarAvaliacaoID : String;
    function GetRotinaLancarParecerID : String;
    function GetRotinaAprovarOrdemServicoID : String;
    function GetRotinaLancarAtendimentoID : String;
    function GetRotinaFinalizarOrdemServicoID : String;
    function GetRotinaFaturarOrdemServicoID : String;
    function GetRotinaGerarImprimirBoletoID : String;

    function PossuiTitulosPagos(const aAno : Smallint; const aControle : Integer) : Boolean;
    function GetTotalValorFormaPagto : Currency;
    function GetTotalValorFormaPagto_APrazo : Currency;
    function GetTotalValorServicos : Currency;
    function GetGerarEstoqueCliente : Integer; virtual; abstract;
    function FormaPagtoEmitiBoleto(const aFormaPagto : Integer) : Boolean;
    function BoletosGerados : Boolean;

    function ServicosAprovados : Boolean;
    function ProdutosAprovados : Boolean;
  public
    { Public declarations }
    property RotinaInserirServicosID  : String read GetRotinaInserirServicosID;
    property RotinaInserirProdutosID  : String read GetRotinaInserirProdutosID;
    property RotinaInserirTecnicosID  : String read GetRotinaInserirTecnicosID;
    property RotinaInserirEventosID   : String read GetRotinaInserirEventosID;
    property RotinaFinalizarEdicaoID  : String read GetRotinaFinalizarEdicaoID;
    property RotinaIniciarAvaliacaoID : String read GetRotinaIniciarAvaliacaoID;
    property RotinaLancarParecerID    : String read GetRotinaLancarParecerID;
    property RotinaAprovarOrdemServicoID   : String read GetRotinaAprovarOrdemServicoID;
    property RotinaLancarAtendimentoID     : String read GetRotinaLancarAtendimentoID;
    property RotinaFinalizarOrdemServicoID : String read GetRotinaFinalizarOrdemServicoID;
    property RotinaFaturarOrdemServicoID   : String read GetRotinaFaturarOrdemServicoID;
    property RotinaGerarImprimirBoletoID   : String read GetRotinaGerarImprimirBoletoID;
  end;

(*
  Tabelas:
  - TBOS
  - TBOS_FORMAPAGTO
  - TBOS_SERVICO
  - TBOS_PRODUTO
  - TBOS_TECNICO
  - TBOS_EVENTO
  - TBCONTREC
  - TBPRODUTO
  - TBUNIDADEPROD
  - TBCLIENTE
  - TBOS_EQUIPAMENTO
  - TBCLIENTE_EQUIPAMENTO
  - SYS_TIPO_EQUIPAMENTO
  - TBFORMPAGTO
  - TBVENDEDOR

  Views:
  - VW_CONDICAOPAGTO
  - VW_EMPRESA

  Procedures:
  - GET_LIMITE_DISPONIVEL_CLIENTE

*)

var
  ViewOS: TViewOS;

implementation

uses
  DateUtils, SysConst, UFuncoes, UDMRecursos, UDMBusiness, UDMNFe, UDMNFSe,
  View.Cliente, UGeTabelaCNAE, View.IBPT, View.CondicaoPagto, UGeGerarBoletos,
  UGeEfetuarPagtoREC, UGeEquipamento, UGeOSFormaPagto, UGeOSConfirmaTitulos,
  UGeOSCancelar, View.MemoData,
  SGE.Controller.Factory,
  SGE.Controller;

{$R *.dfm}

(*

  Relação de Rotinas para controle de permissão:

   1 - Inserir
   2 - Editar
   3 - Excluir
   4 - Imprimir
   5 - Pesquisar

   6 - Inserção/Edição de Serviços
   7 - Inserção/Edição de Produtos
   8 - Inserção/Edição de Técnicos
   9 - Inserção/Edição de Eventos

  11 - Finalizar Edição
  12 - Iniciar Avaliação
  13 - Lançar Parecer/Diagnóstico
  14 - Aprovar OS
  15 - Iniciar Atendimento
  16 - Finalizar OS
  17 - Faturar OS
   
  18 - Gerar NFS-e
  19 - Cancelar OS
  20 - Gerar/Imprimir Boletos
  21 - Cancelar Pagamentos
  
*)

(*
  IMR - 11/12/2026 :
    O data module "DMNFSe" (impressão de OS, orçamento e cupom) deixou de ser
    criado na abertura do SGI e passa a ser criado aqui, na primeira vez em que a
    tela de OS é aberta. Esta tela é a única que o utiliza.
*)
procedure TViewOS.FormCreate(Sender: TObject);
begin
  if not Assigned(DMNFSe) then
    DMNFSe := TDMNFSe.Create(Application);

  sGeneratorName := 'GEN_OS_' + FormatFloat('0000', YearOf(GetDateDB));
  CriarGenerator(sGeneratorName, 0);

  FController := TControllerFactory.New.OS;

  // Ligar os DataSources de detalhe aos DataSets dos controllers (antes, componentes IBX no DFM)
  dtsOSEquipamentos.DataSet := Controller.Equipamentos.DAO.DataSet;
  dtsOSFormaPagto.DataSet   := Controller.FormasPagto.DAO.DataSet;
  dtsOSServicos.DataSet     := Controller.Servicos.DAO.DataSet;
  dtsOSProdutos.DataSet     := Controller.Produtos.DAO.DataSet;
  dtsOSTecnicos.DataSet     := Controller.Tecnicos.DAO.DataSet;
  dtsTitulos.DataSet        := Controller.Titulos.DAO.DataSet;
  dtsOSEventos.DataSet      := Controller.Eventos.DAO.DataSet;

  inherited;

  // Eventos dos DataSets
  FController.DAO.DataSet.AfterCancel := DataSetOSAfterCancel;
  FController.DAO.DataSet.OnNewRecord := DataSetOSNewRecord;

  dtsOSEquipamentos.DataSet.AfterScroll := DataSetEquipamentosAfterScroll;
  dtsOSEquipamentos.DataSet.OnNewRecord := DataSetEquipamentosNewRecord;
  dtsOSFormaPagto.DataSet.BeforePost    := DataSetFormaPagtoBeforePost;
  dtsOSFormaPagto.DataSet.OnNewRecord   := DataSetFormaPagtoNewRecord;
  dtsOSServicos.DataSet.OnNewRecord     := DataSetServicosNewRecord;
  dtsOSProdutos.DataSet.OnNewRecord     := DataSetProdutosNewRecord;
  dtsOSTecnicos.DataSet.OnNewRecord     := DataSetTecnicosNewRecord;
  dtsOSEventos.DataSet.OnNewRecord      := DataSetEventosNewRecord;

  // Configurar tabela de cadastro
  Tabela
    .Display('CONTROLE', 'CONTROLE', '0000000', True)
    .Display('EMPRESA', 'Empresa', True)
    .Display('CLIENTE', 'Cliente', True)
    .Display('DATA_CADASTRO', 'DATA_CADASTRO', 'dd/mm/yyyy hh:mm', False)
    .Display('DATA_EMISSAO', 'Data', True)
    .Display('VENDEDOR', 'Responsável Técnico', False)
    .Display('STATUS', 'STATUS', TAlignment.taLeftJustify, False)
    .Display('RELATO_SOLICITACAO', 'Relato / Solicitação', True)
    .Display('TOTAL_CUSTO', 'TOTAL_CUSTO', ',0.00', False)
    .Display('TOTAL_SERVICO', 'TOTAL_SERVICO', ',0.00', False)
    .Display('TOTAL_PRODUTO', 'TOTAL_PRODUTO', ',0.00', False)
    .Display('TOTAL_DESCONTOS_SERVICOS', 'TOTAL_DESCONTOS_SERVICOS', ',0.00', False)
    .Display('TOTAL_DESCONTOS_PRODUTOS', 'TOTAL_DESCONTOS_PRODUTOS', ',0.00', False)
    .Display('TOTAL_DESCONTOS', 'TOTAL_DESCONTOS', ',0.00', False)
    .Display('TOTAL_OS', 'TOTAL_OS', ',0.00', False)
    .Display('TOTAL_BRUTO', 'TOTAL_BRUTO', ',0.00', False)
    .Display('TOTAL_LIQUIDO', 'TOTAL_LIQUIDO', ',0.00', False)
    .Display('TOTAL_APROVADO_SERVICO', 'TOTAL_APROVADO_SERVICO', ',0.00', False)
    .Display('TOTAL_APROVADO_PRODUTO', 'TOTAL_APROVADO_PRODUTO', ',0.00', False)
    .Display('NFS_CNAE', 'CNAE', False)
    .Display('NFS_NCM', 'NCM', False);

  RotinaID := ROTINA_MOV_ORDEM_SERV_ID;

  CarregarLista(fdQryEmpresa);
  CarregarLista(fdQryVendedorTecnico);
  CarregarLista(cdsFormaPagto);
  CarregarLista(cdsCondicaoPagto);
  CarregarLista(fdQryTipoComissao);

  TbsNFSe.TabVisible     := False;
  btbtnGerarNFSe.Visible := False;

  e1Data.Date := GetMenorDataEmissaoOS;
  e2Data.Date := GetDateDB;
  fDataAtual  := e2Data.Date;

  DisplayFormatCodigo := '###0000000';
  ControlFirstEdit    := dbEmpresa;
  AbrirTabelaAuto     := True;

  NomeTabela      := 'TBOS';
  CampoCodigo     := 'os.controle';
  CampoDescricao  := 'cl.nome';
  CampoOrdenacao  := 'os.ano, os.controle';
  WhereAdditional := '(os.data_emissao between ' +
                        QuotedStr( FormatDateTime('yyyy-mm-dd', e1Data.Date) ) + ' and ' +
                        QuotedStr( FormatDateTime('yyyy-mm-dd', e2Data.Date) ) + ')';

  if ( RdgStatusOS.ItemIndex > 0 ) then
    WhereAdditional := WhereAdditional + ' and (os.status = ' + IntToStr(RdgStatusOS.ItemIndex - 1) + ')';

  PosicionarGuias;

  TbsLocalRealizacao.Caption := IfThen(gSistema.Codigo = SISTEMA_GESTAO_IND, 'Local de Realização', 'Local de Entrega/Realização');

  if GetUserPermitirAlterarValorVenda then
  begin
    dbServicoValorUnit.ReadOnly := False;
    dbServicoValorUnit.TabStop  := True;
    dbServicoValorUnit.Color    := dbProduto.Color;

    dbProdutoValorUnit.ReadOnly := False;
    dbProdutoValorUnit.TabStop  := True;
    dbProdutoValorUnit.Color    := dbProduto.Color;
  end;

  FController.DAO.DataSet.AfterScroll := DataSetOSAfterScroll;
end;

procedure TViewOS.btbtnIncluirClick(Sender: TObject);
var
  iAno ,
  iNum : Integer;
begin
  iAno := YearOf(GetDateDB);
  iNum := GetGeneratorID(sGeneratorName);

  inherited;

  if ( not OcorreuErro ) then
  begin
    CampoOS('ANO').AsInteger      := iAno;
    CampoOS('CONTROLE').AsInteger := iNum;

    // O StateChange do Append rodou com ANO = 0 e deixou os detalhes sem
    // AutoEdit (serviços/produtos/eventos não podiam ser inseridos)
    DtSrcTabelaStateChange( DtSrcTabela );

    AbrirTabelaEquipamentos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
    AbrirTabelaFormasPagto ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
    AbrirTabelaServicos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
    AbrirTabelaProdutos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
    AbrirTabelaTecnicos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
    AbrirTabelaTitulos     ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
    AbrirTabelaEventos     ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );

    RdgStatusOS.ItemIndex := 0;

    ZerarFormaPagto;
    PosicionarGuias;
  end;
end;



procedure TViewOS.AbrirTabelaEquipamentos(const aAno: Smallint;
  const aControle: Integer);
begin
  Controller.CarregarEquipamentos(aAno, aControle);

  TTabelaController
    .New
    .Tabela(dtsOSEquipamentos.DataSet)
      .Display('CONTROLE', 'CONTROLE', True)
      .Display('EQUIPAMENTO', 'Equipamento', TAlignment.taCenter, True)
      .Display('TECNICO', 'Responsável Dev.', False)
      .Display('OBSERVACAO', 'Observações', False)
      .Display('DEVOLVIDO', 'DEVOLVIDO', TAlignment.taCenter, False)
      .Display('DATA_ENTREGA', 'DATA_ENTREGA', 'dd/mm/yyyy', False)
      .Display('HORA_ENTREGA', 'HORA_ENTREGA', 'hh:mm', False)
      .Display('DESCRICAO', 'Descrição', False)
      .Display('MARCA', 'Marca', False)
      .Display('MODELO', 'Modelo', False)
      .Display('REFERENCIA', 'Referencia', False)
      .Display('SERIAL', 'Serial', False)
      .Display('TIPO', 'Tipo', False)
    .Configurar;

  HabilitarDesabilitar_Btns;
end;

procedure TViewOS.HabilitarDesabilitar_Btns;
begin
  if ( pgcGuias.ActivePage = tbsCadastro ) then
  begin
    TbsEquipamento.TabVisible   := (gSistema.Codigo = SISTEMA_GESTAO_COM) and ((CampoOS('STATUS').AsInteger = STATUS_OS_EDT) or ((CampoOS('STATUS').AsInteger > STATUS_OS_EDT) and (dtsOSEquipamentos.DataSet.RecordCount > 0)));
    btbtnControleOS.Enabled     := (CampoOS('ANO').AsInteger > 0) and (CampoOS('STATUS').AsInteger < STATUS_OS_NFS);

    nmImprimirOS.Enabled        := (CampoOS('ANO').AsInteger > 0) and (CampoOS('STATUS').AsInteger <> STATUS_OS_EDT);
    nmImprimirOrcamento.Enabled := (CampoOS('ANO').AsInteger > 0) and (CampoOS('STATUS').AsInteger <> STATUS_OS_EDT) and (CampoOS('STATUS').AsInteger <> STATUS_OS_CAN);

    mnFinalizarEdicao.Enabled   := (CampoOS('ANO').AsInteger > 0) and (CampoOS('STATUS').AsInteger = STATUS_OS_EDT);
    mnIniciarAvaliacao.Enabled  := (CampoOS('ANO').AsInteger > 0) and (CampoOS('STATUS').AsInteger = STATUS_OS_ABR);
    mnLancarParecer.Enabled     := (CampoOS('ANO').AsInteger > 0) and (CampoOS('STATUS').AsInteger in [STATUS_OS_ABR, STATUS_OS_AVL, STATUS_OS_PAR]); // Pode ser lançado mais de 1 parecer/diagnóstico
    mnAprovarOS.Enabled         := (CampoOS('ANO').AsInteger > 0) and (CampoOS('STATUS').AsInteger in [STATUS_OS_ABR, STATUS_OS_AVL, STATUS_OS_PAR]) and (CampoOS('TOTAL_SERVICO').AsCurrency > 0);
    mnLancarAtendimento.Enabled := (CampoOS('ANO').AsInteger > 0) and (CampoOS('STATUS').AsInteger in [STATUS_OS_APR, STATUS_OS_ATE]); // Marcar OS como atendimento iniciado
    mnFinalizarOS.Enabled       := (CampoOS('ANO').AsInteger > 0) and (CampoOS('STATUS').AsInteger in [STATUS_OS_APR, STATUS_OS_ATE]); // Marcar OS como atendimento finalizado
    mnFaturarOS.Enabled         := (CampoOS('ANO').AsInteger > 0) and (CampoOS('STATUS').AsInteger = STATUS_OS_FIN);

    BtnTecnicoAtualizarComissao.Enabled := (CampoOS('ANO').AsInteger > 0) and (CampoOS('STATUS').AsInteger >= STATUS_OS_APR) and (CampoOS('STATUS').AsInteger <= STATUS_OS_FAT) and (dtsOSTecnicos.DataSet.RecordCount > 0);

//    btnRegerarTitulo.Enabled := (CampoOS('STATUS').AsInteger in [STATUS_OS_FIN, STATUS_OS_FAT]) and (dtsTitulos.DataSet.RecordCount = 0);
//    btnTituloEditar.Enabled  := (CampoOS('STATUS').AsInteger in [STATUS_OS_FIN, STATUS_OS_FAT]) and (not dtsTitulos.DataSet.IsEmpty);
    btnRegerarTitulo.Enabled := (CampoOS('STATUS').AsInteger in [STATUS_OS_FAT]) and (dtsTitulos.DataSet.RecordCount = 0);
    btnTituloEditar.Enabled  := (CampoOS('STATUS').AsInteger in [STATUS_OS_FAT]) and (not dtsTitulos.DataSet.IsEmpty);

(*
    btbtnFinalizar.Enabled   := (CampoOS('STATUS').AsInteger < STATUS_VND_FIN) and (not cdsTabelaItens.IsEmpty) and (not cdsVendaFormaPagto.IsEmpty);
    btbtnGerarNFe.Enabled    := (CampoOS('STATUS').AsInteger = STATUS_VND_FIN) and (not cdsTabelaItens.IsEmpty);
    btbtnCancelarVND.Enabled := ( (CampoOS('STATUS').AsInteger = STATUS_VND_FIN) or (CampoOS('STATUS').AsInteger = STATUS_VND_NFE) );

    BtnTransporteInforme.Enabled := btbtnFinalizar.Enabled or btbtnGerarNFe.Enabled;

    btnGerarBoleto.Enabled   := GetEstacaoEmitiBoleto and (CampoOS('STATUS').AsInteger = STATUS_VND_FIN); // and (CampoOS('FORMAPAGTO_COD').AsInteger = GetCondicaoPagtoIDBoleto);

    nmGerarImprimirBoletos.Enabled := (not dtsTitulos.DataSet.IsEmpty) and (CampoOS('STATUS').AsInteger < STATUS_VND_CAN);

    nmImprimirDANFE.Enabled      := (CampoOS('STATUS').AsInteger = STATUS_VND_NFE);
    nmGerarDANFEXML.Enabled      := (CampoOS('STATUS').AsInteger = STATUS_VND_NFE);
    nmEnviarEmailCliente.Enabled := (CampoOS('STATUS').AsInteger = STATUS_VND_NFE);

    TbsInformeNFe.TabVisible    := (CampoOS('LOTE_NFE_NUMERO').AsInteger > 0);
    nmPpLimparDadosNFe.Enabled  := (CampoOS('LOTE_NFE_NUMERO').AsInteger > 0) and (CampoOS('NFE').AsCurrency = 0);
    BtnLimparDadosNFe.Enabled   := (CampoOS('LOTE_NFE_NUMERO').AsInteger > 0) and (CampoOS('NFE').AsCurrency = 0);
    BtnCorrigirDadosNFe.Enabled := (CampoOS('STATUS').AsInteger = STATUS_VND_FIN) and (CampoOS('NFE').AsCurrency = 0);
*)
    TbsNFSe.TabVisible    := (Trim(CampoOS('NFS_LOTE').AsString) <> EmptyStr);

    if TbsEquipamento.TabVisible then
      pgcServicoDetalhe.ActivePage := TbsEquipamento;
  end
  else
  begin
    TbsEquipamento.TabVisible   := True;
    btbtnControleOS.Enabled     := False;

    mnFinalizarEdicao.Enabled   := False;
    mnIniciarAvaliacao.Enabled  := False;
    mnLancarParecer.Enabled     := False;
    mnAprovarOS.Enabled         := False;
    mnLancarAtendimento.Enabled := False;
    mnFinalizarOS.Enabled       := False;
    mnFaturarOS.Enabled         := False;

    BtnTecnicoAtualizarComissao.Enabled := False;

    btnRegerarTitulo.Enabled := False;
    btnTituloEditar.Enabled  := False;
(*
    btbtnFinalizar.Enabled   := False;
    btbtnGerarNFe.Enabled    := False;
    btbtnCancelarVND.Enabled := False;

    BtnTransporteInforme.Enabled := False;

    nmGerarImprimirBoletos.Enabled := (not dtsTitulos.DataSet.IsEmpty) and (CampoOS('STATUS').AsInteger < STATUS_VND_CAN);

    nmImprimirDANFE.Enabled      := (CampoOS('STATUS').AsInteger = STATUS_VND_NFE);
    nmGerarDANFEXML.Enabled      := (CampoOS('STATUS').AsInteger = STATUS_VND_NFE);
    nmEnviarEmailCliente.Enabled := False;

    TbsInformeNFe.TabVisible    := (CampoOS('LOTE_NFE_NUMERO').AsInteger > 0);
    nmPpLimparDadosNFe.Enabled  := (CampoOS('LOTE_NFE_NUMERO').AsInteger > 0) and (CampoOS('NFE').AsCurrency = 0);
    BtnLimparDadosNFe.Enabled   := (CampoOS('LOTE_NFE_NUMERO').AsInteger > 0) and (CampoOS('NFE').AsCurrency = 0);
    BtnCorrigirDadosNFe.Enabled := (CampoOS('STATUS').AsInteger = STATUS_VND_FIN) and (CampoOS('NFE').AsCurrency = 0);
*)
    TbsNFSe.TabVisible    := False;
  end;
end;

procedure TViewOS.DataSetEquipamentosAfterScroll(DataSet: TDataSet);
begin
  pnlEquipamentoEntrega.Visible    := ( CampoEquipamento('DEVOLVIDO').AsInteger = 1 );
  BtnEquipamentoDevolver.Enabled   := ((dtsOSEquipamentos.DataSet.State = dsBrowse) and (dtsOSEquipamentos.DataSet.RecordCount > 0) and (CampoEquipamento('DEVOLVIDO').AsInteger = 0) );
  dbEquipamentoObservacao.ReadOnly := ( CampoEquipamento('DEVOLVIDO').AsInteger = 1 );
end;

procedure TViewOS.ControlEditExit(Sender: TObject);
var
  LimiteDesc,
  Perc      : Variant;
  cPrecoVND : Currency;
begin
  inherited;

  if ( Sender = dbServico ) then
    if ( dtsOSServicos.DataSet.State in [dsEdit, dsInsert] ) then
      CarregarDadosServicoProduto( dtsOSServicos.DataSet, dbServico.Text, taISS );

  if ( Sender = dbProduto ) then
    if ( dtsOSProdutos.DataSet.State in [dsEdit, dsInsert] ) then
      CarregarDadosServicoProduto( dtsOSProdutos.DataSet, dbProduto.Text, taICMS );

  if ( (Sender = dbServicoQuantidade) or (Sender = dbServicoValorUnit) or (Sender = dbServicoDesconto) ) then
    if ( dtsOSServicos.DataSet.State in [dsEdit, dsInsert] ) then
    begin
      if ( CampoServico('PUNIT_PROMOCAO').IsNull ) then
        CampoServico('PUNIT_PROMOCAO').AsCurrency := 0;

      if ( CampoServico('PUNIT').IsNull ) then
        CampoServico('PUNIT').AsCurrency := 0;

      if ( CampoServico('DESCONTO').IsNull ) then
        CampoServico('DESCONTO').AsCurrency := 0;

      cPrecoVND := CampoServico('PUNIT').AsCurrency;

      CampoServico('DESCONTO_VALOR').AsCurrency := cPrecoVND * CampoServico('DESCONTO').AsCurrency / 100;
      CampoServico('PFINAL').AsCurrency         := cPrecoVND - CampoServico('DESCONTO_VALOR').AsCurrency;
      CampoServico('TOTAL_CUSTO').AsCurrency    := CampoServico('QTDE').AsCurrency * CampoServico('CUSTO').AsCurrency;
      CampoServico('TOTAL_BRUTO').AsCurrency    := CampoServico('QTDE').AsCurrency * cPrecoVND;
      CampoServico('TOTAL_DESCONTO').AsCurrency := CampoServico('QTDE').AsCurrency * CampoServico('DESCONTO_VALOR').AsCurrency;
      CampoServico('TOTAL_LIQUIDO').AsCurrency  := CampoServico('TOTAL_BRUTO').AsCurrency - CampoServico('TOTAL_DESCONTO').AsCurrency;;
    end;

  if ( (Sender = dbProdutoQuantidade) or (Sender = dbProdutoValorUnit) or (Sender = dbProdutoDesconto) ) then
    if ( dtsOSProdutos.DataSet.State in [dsEdit, dsInsert] ) then
    begin
      if ( CampoProduto('PUNIT_PROMOCAO').IsNull ) then
        CampoProduto('PUNIT_PROMOCAO').AsCurrency := 0;

      if ( CampoProduto('PUNIT').IsNull ) then
        CampoProduto('PUNIT').AsCurrency := 0;

      if ( CampoProduto('DESCONTO').IsNull ) then
        CampoProduto('DESCONTO').AsCurrency := 0;

      cPrecoVND := CampoProduto('PUNIT').AsCurrency;

      CampoProduto('DESCONTO_VALOR').AsCurrency := cPrecoVND * CampoProduto('DESCONTO').AsCurrency / 100;
      CampoProduto('PFINAL').AsCurrency         := cPrecoVND - CampoProduto('DESCONTO_VALOR').AsCurrency;
      CampoProduto('TOTAL_CUSTO').AsCurrency    := CampoProduto('QTDE').AsCurrency * CampoProduto('CUSTO').AsCurrency;
      CampoProduto('TOTAL_BRUTO').AsCurrency    := CampoProduto('QTDE').AsCurrency * cPrecoVND;
      CampoProduto('TOTAL_DESCONTO').AsCurrency := CampoProduto('QTDE').AsCurrency * CampoProduto('DESCONTO_VALOR').AsCurrency;
      CampoProduto('TOTAL_LIQUIDO').AsCurrency  := CampoProduto('TOTAL_BRUTO').AsCurrency - CampoProduto('TOTAL_DESCONTO').AsCurrency;;
    end;

  if ( Sender = dbTecnicoTipoComissao ) then
    if ( dtsOSTecnicos.DataSet.State in [dsEdit, dsInsert] ) then
      if (dbTecnicoTipoComissao.Field.AsInteger = 0) then // Comissão por Percentual
        CampoTecnico('COMISSAO_VALOR').AsCurrency := 0.0
      else
      if (dbTecnicoTipoComissao.Field.AsInteger = 1) then // Comissão por Valor (R$)
        CampoTecnico('COMISSAO_PERCENTUAL').AsCurrency := 0.0;

  if ( (Sender = dbEquipamentoObservacao) or (Sender = dbEquipamentoEstadoEntrega) ) then
    if BtnEquipamentoSalvar.Visible and BtnEquipamentoSalvar.Enabled then
      BtnEquipamentoSalvar.SetFocus;

  if ( Sender = dbServicoTotalLiquido ) then
    if ( BtnServicoSalvar.Visible and BtnServicoSalvar.Enabled ) then
      BtnServicoSalvar.SetFocus;

  if ( Sender = dbProdutoTotalLiquido ) then
    if ( BtnProdutoSalvar.Visible and BtnProdutoSalvar.Enabled ) then
      BtnProdutoSalvar.SetFocus;

  if ( Sender = dbTecnicoValorComissao ) then
    if ( BtnTecnicoSalvar.Visible and BtnTecnicoSalvar.Enabled ) then
      BtnTecnicoSalvar.SetFocus;
end;

procedure TViewOS.DtSrcTabelaStateChange(Sender: TObject);
begin
  inherited;
  FiltrarTecnicosChange(Sender);

  dtsOSEquipamentos.AutoEdit := DtSrcTabela.AutoEdit and (CampoOS('STATUS').AsInteger < STATUS_OS_AVL);
  dtsOSFormaPagto.AutoEdit   := DtSrcTabela.AutoEdit and (CampoOS('STATUS').AsInteger < STATUS_OS_FAT); // A forma/condição de pagamento poderá ser alterada enquanto a OS não tiver sido faturada

  dtsOSServicos.AutoEdit     := (CampoOS('ANO').AsInteger > 0) and (CampoOS('STATUS').AsInteger < STATUS_OS_APR);
  dtsOSProdutos.AutoEdit     := (CampoOS('ANO').AsInteger > 0) and (CampoOS('STATUS').AsInteger < STATUS_OS_APR);
  dtsOSTecnicos.AutoEdit     := (CampoOS('ANO').AsInteger > 0) and (CampoOS('STATUS').AsInteger > STATUS_OS_PAR) and (CampoOS('STATUS').AsInteger < STATUS_OS_FAT); // Enquanto não for faturada, as comissões podem ser definidas

  dtsOSEventos.AutoEdit      := (CampoOS('ANO').AsInteger > 0) and (CampoOS('STATUS').AsInteger < STATUS_OS_FIN);
end;

procedure TViewOS.AbrirTabelaFormasPagto(const aAno: Smallint;
  const aControle: Integer);
begin
  Controller.CarregarFormasPagto(aAno, aControle);

  TTabelaController
    .New
    .Tabela(dtsOSFormaPagto.DataSet)
      .Display('CONTROLE', 'CONTROLE', True)
      .Display('VALOR_FPAGTO', 'VALOR_FPAGTO', ',0.00', False)
      .Display('VALOR_RECEBIDO', 'VALOR_RECEBIDO', ',0.00', False)
    .Configurar;

  HabilitarDesabilitar_Btns;
end;

procedure TViewOS.DataSetOSAfterCancel(DataSet: TDataSet);
begin
  AbrirTabelaEquipamentos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  AbrirTabelaFormasPagto ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  AbrirTabelaServicos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  AbrirTabelaProdutos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  AbrirTabelaTecnicos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  AbrirTabelaTitulos     ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  AbrirTabelaEventos     ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
end;

procedure TViewOS.btbtnExcluirClick(Sender: TObject);
var
  sMsg : String;
begin
  RecarregarRegistro;

  if ( CampoOS('STATUS').AsInteger > STATUS_OS_AVL ) then
  begin
    Case CampoOS('STATUS').AsInteger of
      STATUS_OS_AVL : sMsg := 'Esta OS não pode ser excluída porque já está em avaliação.';
      STATUS_OS_PAR : sMsg := 'Esta OS não pode ser excluída porque já possui parecer/diagnóstico lançado.';
      STATUS_OS_APR : sMsg := 'Esta OS não pode ser excluída porque já foi aprovada pelo cliente para realização/faturamento.';
      STATUS_OS_ATE : sMsg := 'Esta OS não pode ser excluída porque já está em atendimento.';
      STATUS_OS_FIN : sMsg := 'Esta OS não pode ser excluída porque já está finalizada.';
      STATUS_OS_FAT : sMsg := 'Esta OS não pode ser excluída porque já está faturada.';
      STATUS_OS_NFS : sMsg := 'Esta OS não pode ser excluída porque já está possui Nota Fiacal de Serviço emitida.';
      STATUS_OS_CAN : sMsg := 'Esta OS não pode ser excluída porque já está cancelada.';
    end;

    ShowWarning(sMsg);
    Abort;
  end
  else
  begin
    inherited;
    if ( not OcorreuErro ) then
    begin
      AbrirTabelaEquipamentos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaFormasPagto ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaServicos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaProdutos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaTecnicos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaTitulos     ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaEventos     ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
    end;
  end;
end;

procedure TViewOS.RecarregarRegistro;
var
  iAno ,
  iCod : Integer;
  sID  : String;
begin
  if ( DtSrcTabela.DataSet.State in [dsEdit, dsInsert] ) then
    Exit;

  if (DtSrcTabela.DataSet.RecordCount = 0) then
    sID := EmptyStr
  else
    sID := Trim(CampoOS('CONTROLE').AsString);

  if ( sID <> EmptyStr ) then
  begin
    iAno := CampoOS('ANO').AsInteger;
    iCod := CampoOS('CONTROLE').AsInteger;

    edtFiltrar.Text       := EmptyStr;
    RdgStatusOS.ItemIndex := 0;

    if (CampoOS('DATA_EMISSAO').AsDateTime < e1Data.Date) then
      e1Data.Date := CampoOS('DATA_EMISSAO').AsDateTime;

    if (CampoOS('DATA_EMISSAO').AsDateTime > e2Data.Date) then
      e2Data.Date := CampoOS('DATA_EMISSAO').AsDateTime;

    //DtSrcTabela.DataSet.Close;
    //DtSrcTabela.DataSet.Open;
    btnFiltrar.Click;
    
    if not DtSrcTabela.DataSet.Locate('ANO;CONTROLE', VarArrayOf([iAno, iCod]), []) then
    begin
      ShowWarning('Erro ao verificar a integridade do registros.' + #13 + 'Favor pesquisar novamente a OS.');
      Abort;
    end;
  end;
end;

procedure TViewOS.btbtnSalvarClick(Sender: TObject);
var
  cValorAPagar  ,
  cValorServico : Currency;
begin
  if ( dtsOSFormaPagto.DataSet.State in [dsEdit, dsInsert] ) then
    dtsOSFormaPagto.DataSet.Post;

  cValorAPagar := GetTotalValorServicos;

  if (btbtnSalvar.Visible and btbtnSalvar.Enabled) then
    btbtnSalvar.SetFocus;

  // Verificar dados da(s) Forma(s) de Pagamento(s)

  if ( dtsOSFormaPagto.DataSet.RecordCount = 0 ) then
  begin
    ShowWarning('Favor informar a forma e/ou condição de pagamento');
    pgcServicoFinalizar.ActivePage := TbsRecebimento;
    dbgFormaPagto.SetFocus;
  end
  else
  if ( GetTotalValorFormaPagto < 0 ) then
  begin
    ShowWarning('Favor informar corretamente o valor de cada forma/condição de pagamento');
    pgcServicoFinalizar.ActivePage := TbsRecebimento;
    dbgFormaPagto.SetFocus;
  end
  else
  if ( GetTotalValorFormaPagto > cValorAPagar ) then
  begin
    ShowWarning('O Total A Pagar informado na forma/condição de pagamento é MAIOR que o Valor Líquido da OS.' + #13#13 + 'Favor corrigir os valores.');
    pgcServicoFinalizar.ActivePage := TbsRecebimento;
    dbgFormaPagto.SetFocus;
  end
  else
  if ( GetTotalValorFormaPagto < cValorAPagar ) then
  begin
    ShowWarning('O Total A Pagar informado na forma/condição de pagamento é MENOR que o Valor Líquido da OS.' + #13#13 + 'Favor corrigir os valores.');
    pgcServicoFinalizar.ActivePage := TbsRecebimento;
    dbgFormaPagto.SetFocus;
  end
  else
  begin

    SetCompetencia(CampoOS('DATA_EMISSAO').AsDateTime);
    CampoOS('COMPETENCIA').Value := StrToInt(FormatDateTime('YYYYMM', CampoOS('DATA_EMISSAO').AsDateTime));

    inherited;
    
    if ( not OcorreuErro ) then
    begin
        // Salvar Equipamentos

      if ( dtsOSEquipamentos.DataSet.State in [dsEdit, dsInsert] ) then
        dtsOSEquipamentos.DataSet.Post;

      GravarAlteracoes(Controller.Equipamentos);

      // Salvar Formas de Pagamentos

      if ( dtsOSFormaPagto.DataSet.State in [dsEdit, dsInsert] ) then
        dtsOSFormaPagto.DataSet.Post;

      GravarAlteracoes(Controller.FormasPagto);

      // Salvar Serviços

      if ( dtsOSServicos.DataSet.State in [dsEdit, dsInsert] ) then
        dtsOSServicos.DataSet.Post;

      GravarAlteracoes(Controller.Servicos);

      // Salvar Produtos

      if ( dtsOSProdutos.DataSet.State in [dsEdit, dsInsert] ) then
        dtsOSProdutos.DataSet.Post;

      GravarAlteracoes(Controller.Produtos);

      // Salvar Tecnicos

      if ( dtsOSTecnicos.DataSet.State in [dsEdit, dsInsert] ) then
        dtsOSTecnicos.DataSet.Post;

      GravarAlteracoes(Controller.Tecnicos);

      // Salvar Históricos

      if ( dtsOSEventos.DataSet.State in [dsEdit, dsInsert] ) then
        dtsOSEventos.DataSet.Post;

      GravarAlteracoes(Controller.Eventos);

      CommitTransaction;

      // Reabrir tabelas da OS

      AbrirTabelaEquipamentos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaFormasPagto ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaServicos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaProdutos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaTecnicos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaTitulos     ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaEventos     ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );

      // Corrigir Total Forma Pagto

      cValorServico := GetTotalValorServicos;

      if ( (dtsOSFormaPagto.DataSet.RecordCount = 1) and (CampoFormaPagto('VALOR_FPAGTO').AsCurrency <> CampoOS('TOTAL_LIQUIDO').AsCurrency) ) then
      begin
        dtsOSFormaPagto.DataSet.Edit;
        CampoFormaPagto('VALOR_FPAGTO').AsCurrency := cValorServico;
        dtsOSFormaPagto.DataSet.Post;
        GravarAlteracoes(Controller.FormasPagto);

        if ( DtSrcTabela.DataSet.State in [dsEdit, dsInsert] ) then
        begin
          DtSrcTabela.DataSet.Post;
          GravarAlteracoes(FController);
        end;

        CommitTransaction;
      end;
    end;

  end;
end;

procedure TViewOS.pgcGuiasChange(Sender: TObject);
begin
  inherited;
  DtSrcTabelaStateChange( DtSrcTabela );

  AbrirTabelaEquipamentos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  AbrirTabelaFormasPagto ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  AbrirTabelaServicos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  AbrirTabelaProdutos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  AbrirTabelaTecnicos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  AbrirTabelaTitulos     ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  AbrirTabelaEventos     ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );

  HabilitarDesabilitar_Btns;
end;

(*
  IMR - 11/12/2026 :
    Ao cancelar uma inclusão, a "TViewPadraoCadastro" reabre a consulta da OS.
    Os detalhes são então recarregados para o registro corrente (mesmo padrão
    de "View.Entrada").
*)
procedure TViewOS.btbtnCancelarClick(Sender: TObject);
begin
  inherited;
  if not OcorreuErro then
  begin
    AbrirTabelaEquipamentos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
    AbrirTabelaFormasPagto ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
    AbrirTabelaServicos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
    AbrirTabelaProdutos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
    AbrirTabelaTecnicos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
    AbrirTabelaTitulos     ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
    AbrirTabelaEventos     ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  end;
end;

procedure TViewOS.btbtnAlterarClick(Sender: TObject);
var
  sMsg : String;
begin
  RecarregarRegistro;

  if ( CampoOS('STATUS').AsInteger > STATUS_OS_APR ) then
  begin
    Case CampoOS('STATUS').AsInteger of
      STATUS_OS_AVL : sMsg := 'Esta OS não pode ser alterada porque já está em avaliação.';
      STATUS_OS_PAR : sMsg := 'Esta OS não pode ser alterada porque já possui parecer/diagnóstico lançado.';
      STATUS_OS_APR : sMsg := 'Esta OS não pode ser alterada porque já foi aprovada pelo cliente para realização/faturamento.';
      STATUS_OS_ATE : sMsg := 'Esta OS não pode ser alterada porque já está em atendimento.';
      STATUS_OS_FIN : sMsg := 'Esta OS não pode ser alterada porque já está finalizada.';
      STATUS_OS_FAT : sMsg := 'Esta OS não pode ser alterada porque já está faturada.';
      STATUS_OS_NFS : sMsg := 'Esta OS não pode ser alterada porque já está possui Nota Fiacal de Serviço emitida.';
      STATUS_OS_CAN : sMsg := 'Esta OS não pode ser alterada porque já está cancelada.';
    end;

    ShowWarning(sMsg);
    Abort;
  end
  else
  begin
    inherited;
    if ( not OcorreuErro ) then
    begin
      AbrirTabelaEquipamentos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaFormasPagto ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaServicos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaProdutos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaTecnicos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaTitulos     ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
      AbrirTabelaEventos     ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
    end;
  end;
end;

procedure TViewOS.AbrirTabelaServicos(const aAno: Smallint;
  const aControle: Integer);
begin
  Controller.CarregarServicos(aAno, aControle);

  TTabelaController
    .New
    .Tabela(dtsOSServicos.DataSet)
      .Display('CONTROLE', 'CONTROLE', True)
      .Display('SEQ', 'SEQ', TAlignment.taCenter, False)
      .Display('SERVICO', 'SERVICO', True)
      .Display('QTDE', 'QTDE', ',0.###', False)
      .Display('PUNIT', 'PUNIT', ',0.00', False)
      .Display('PUNIT_PROMOCAO', 'PUNIT_PROMOCAO', ',0.00', False)
      .Display('DESCONTO', 'DESCONTO', ',0.##', False)
      .Display('DESCONTO_VALOR', 'DESCONTO_VALOR', ',0.00#', False)
      .Display('PFINAL', 'PFINAL', ',0.00', False)
      .Display('TOTAL_BRUTO', 'TOTAL_BRUTO', ',0.00', False)
      .Display('TOTAL_DESCONTO', 'TOTAL_DESCONTO', ',0.00', False)
      .Display('TOTAL_LIQUIDO', 'TOTAL_LIQUIDO', ',0.00', False)
      .Display('APROVADO', 'APROVADO', TAlignment.taLeftJustify, False)
      .Display('ALIQUOTA', 'ALIQUOTA', ',0.##', False)
    .Configurar;

  HabilitarDesabilitar_Btns;
end;

procedure TViewOS.dbServicoTotalDescontoButtonClick(Sender: TObject);
var
  sValor : String;
  cValor : Currency;
begin
  if ( dbServicoTotalDesconto.ReadOnly ) then
    Exit;

  if ( dtsOSServicos.DataSet.State in [dsEdit, dsInsert] ) then
  begin
    sValor := InputBox('TOTAL DESCONTO (R$)', 'Favor informar o Valor Total de Desconto:', FormatFloat(',0.00', dbServicoTotalDesconto.Field.AsCurrency));
    sValor := Trim(StringReplace(sValor, '.', '', [rfReplaceAll]));
    cValor := StrToCurrDef(sValor, 0);
    if ( cValor > 0 ) then
    begin
      CampoServico('DESCONTO_VALOR').AsCurrency := cValor / CampoServico('QTDE').AsCurrency;
      CampoServico('DESCONTO').AsCurrency  := CampoServico('DESCONTO_VALOR').AsCurrency / CampoServico('PUNIT').AsCurrency * 100;
      CampoServico('PFINAL').Value         := CampoServico('PUNIT').AsCurrency     - CampoServico('DESCONTO_VALOR').AsCurrency;
      CampoServico('TOTAL_BRUTO').Value    := CampoServico('QTDE').AsCurrency      * CampoServico('PUNIT').AsCurrency;
      CampoServico('TOTAL_DESCONTO').Value := cValor;
      CampoServico('TOTAL_LIQUIDO').Value  := CampoServico('TOTAL_BRUTO').AsCurrency - CampoServico('TOTAL_DESCONTO').AsCurrency;
    end;
  end;
end;

procedure TViewOS.PosicionarGuias;
begin
  if TbsEquipamento.TabVisible then
    pgcServicoDetalhe.ActivePage := TbsEquipamento
  else
  if TbsServicoARealizar.TabVisible then
    pgcServicoDetalhe.ActivePage := TbsServicoARealizar;

  pgcServicoFinalizar.ActivePage := TbsRecebimento;
  pgcServicoProduto.ActivePage   := TbsServico;
end;

procedure TViewOS.AbrirTabelaProdutos(const aAno: Smallint;
  const aControle: Integer);
begin
  Controller.CarregarProdutos(aAno, aControle);

  TTabelaController
    .New
    .Tabela(dtsOSProdutos.DataSet)
      .Display('CONTROLE', 'CONTROLE', True)
      .Display('SEQ', 'SEQ', TAlignment.taCenter, False)
      .Display('PRODUTO', 'PRODUTO', True)
      .Display('QTDE', 'QTDE', ',0.###', False)
      .Display('PUNIT', 'PUNIT', ',0.00', False)
      .Display('PUNIT_PROMOCAO', 'PUNIT_PROMOCAO', ',0.00', False)
      .Display('DESCONTO', 'DESCONTO', ',0.##', False)
      .Display('DESCONTO_VALOR', 'DESCONTO_VALOR', ',0.00#', False)
      .Display('PFINAL', 'PFINAL', ',0.00', False)
      .Display('TOTAL_BRUTO', 'TOTAL_BRUTO', ',0.00', False)
      .Display('TOTAL_DESCONTO', 'TOTAL_DESCONTO', ',0.00', False)
      .Display('TOTAL_LIQUIDO', 'TOTAL_LIQUIDO', ',0.00', False)
      .Display('ALIQUOTA', 'ALIQUOTA', ',0.##', False)
    .Configurar;

  HabilitarDesabilitar_Btns;
end;

procedure TViewOS.dbProdutoTotalDescontoButtonClick(Sender: TObject);
var
  sValor : String;
  cValor : Currency;
begin
  if ( dbProdutoTotalDesconto.ReadOnly ) then
    Exit;

  if ( dtsOSProdutos.DataSet.State in [dsEdit, dsInsert] ) then
  begin
    sValor := InputBox('TOTAL DESCONTO (R$)', 'Favor informar o Valor Total de Desconto:', FormatFloat(',0.00', dbProdutoTotalDesconto.Field.AsCurrency));
    sValor := Trim(StringReplace(sValor, '.', '', [rfReplaceAll]));
    cValor := StrToCurrDef(sValor, 0);
    if ( cValor > 0 ) then
    begin
      CampoProduto('DESCONTO_VALOR').AsCurrency := cValor / CampoProduto('QTDE').AsCurrency;
      CampoProduto('DESCONTO').AsCurrency  := CampoProduto('DESCONTO_VALOR').AsCurrency / CampoProduto('PUNIT').AsCurrency * 100;
      CampoProduto('PFINAL').Value         := CampoProduto('PUNIT').AsCurrency     - CampoProduto('DESCONTO_VALOR').AsCurrency;
      CampoProduto('TOTAL_BRUTO').Value    := CampoProduto('QTDE').AsCurrency      * CampoProduto('PUNIT').AsCurrency;
      CampoProduto('TOTAL_DESCONTO').Value := cValor;
      CampoProduto('TOTAL_LIQUIDO').Value  := CampoProduto('TOTAL_BRUTO').AsCurrency - CampoProduto('TOTAL_DESCONTO').AsCurrency;
    end;
  end;
end;

procedure TViewOS.btnFiltrarClick(Sender: TObject);
begin
  WhereAdditional := '(os.data_emissao between ' +
                        QuotedStr( FormatDateTime('yyyy-mm-dd', e1Data.Date) ) + ' and ' +
                        QuotedStr( FormatDateTime('yyyy-mm-dd', e2Data.Date) ) + ')';

  if ( RdgStatusOS.ItemIndex > 0 ) then
    WhereAdditional := WhereAdditional + ' and (os.status = ' + IntToStr(RdgStatusOS.ItemIndex - 1) + ')';
    
  inherited;
end;

procedure TViewOS.AbrirTabelaTecnicos(const aAno: Smallint;
  const aControle: Integer);
begin
  Controller.CarregarTecnicos(aAno, aControle);

  TTabelaController
    .New
    .Tabela(dtsOSTecnicos.DataSet)
      .Display('CONTROLE', 'CONTROLE', True)
      .Display('TECNICO', 'TECNICO', '##000', TAlignment.taCenter, True)
      .Display('DATA_CADASTRO', 'DATA_CADASTRO', True)
      .Display('COMISSAO_PERCENTUAL', 'COMISSAO_PERCENTUAL', ',0.00', False)
      .Display('COMISSAO_VALOR', 'COMISSAO_VALOR', ',0.00', False)
    .Configurar;

  HabilitarDesabilitar_Btns;
end;

procedure TViewOS.AbrirTabelaTitulos(const aAno: Smallint;
  const aControle: Integer);
begin
  Controller.CarregarTitulos(aAno, aControle);

  TTabelaController
    .New
    .Tabela(dtsTitulos.DataSet)
      .Display('ANOLANC', 'ANOLANC', True)
      .Display('NUMLANC', 'NUMLANC', True)
      .Display('PARCELA', 'Parc.', '00', TAlignment.taCenter, False)
      .Display('CODBANCO', 'Banco', '0000', TAlignment.taCenter, False)
      .Display('NOSSONUMERO', 'Nosso Número', False)
      .Display('DTEMISS', 'Emissão', 'dd/mm/yyyy', TAlignment.taCenter, False)
      .Display('DTVENC', 'Vencimento', 'dd/mm/yyyy', TAlignment.taCenter, False)
      .Display('VALORREC', 'Valor Doc. (R$)', ',0.00', False)
      .Display('PERCENTJUROS', '% Juros', ',0.00', False)
      .Display('PERCENTMULTA', '% Multa', ',0.00', False)
      .Display('PERCENTDESCONTO', '% Desc.', ',0.00', False)
      .Display('VALORRECTOT', 'VALORRECTOT', ',0.00', False)
      .Display('VALORSALDO', 'VALORSALDO', ',0.00', False)
      .Display('BAIXADO', 'BAIXADO', True)
      .Display('BAIXADO_', 'Baixado', TAlignment.taCenter, True)
      .Display('DTREC', 'Data Baixa', 'dd/mm/yyyy', TAlignment.taCenter, False)
    .Configurar;
end;

function TViewOS.FormaPagtoEmitiBoleto(const aFormaPagto : Integer) : Boolean;
begin
  Result := Controller.FormaPagtoEmitiBoleto(aFormaPagto);
end;

function TViewOS.BoletosGerados: Boolean;
begin
  Result := Controller.BoletosGerados;
end;


procedure TViewOS.btnConsultarServicoClick(Sender: TObject);
begin
  MostrarTabelaServicos(Self);
end;

procedure TViewOS.btbtnControleOSClick(Sender: TObject);
begin
  ppControleOS.Popup(btbtnControleOS.ClientOrigin.X, btbtnControleOS.ClientOrigin.Y + btbtnControleOS.Height);
end;

procedure TViewOS.AbrirTabelaEventos(const aAno: Smallint;
  const aControle: Integer);
begin
  Controller.CarregarEventos(aAno, aControle);

  TTabelaController
    .New
    .Tabela(dtsOSEventos.DataSet)
      .Display('CONTROLE', 'CONTROLE', True)
      .Display('DATA_CADASTRO', 'DATA_CADASTRO', True)
      .Display('DATA_EVENTO', 'DATA_EVENTO', True)
      .Display('IMPRIMIR', 'IMPRIMIR', TAlignment.taLeftJustify, False)
    .Configurar;

  HabilitarDesabilitar_Btns;
end;

procedure TViewOS.FiltrarTecnicosChange(Sender: TObject);
begin
  fdQryVendedorTecnico.Filtered := (TDataSource(Sender).DataSet.State in [dsEdit, dsInsert]);
end;

procedure TViewOS.ZerarFormaPagto;
begin
  if not dtsOSFormaPagto.AutoEdit then
    Exit;

  dtsOSFormaPagto.DataSet.First;

  while not dtsOSFormaPagto.DataSet.Eof do
    dtsOSFormaPagto.DataSet.Delete;

  // Adicionar forma de pagamento inicial

  dtsOSFormaPagto.DataSet.Append;
  CampoFormaPagto('FORMAPAGTO').Value    := GetFormaPagtoIDDefault;
  CampoFormaPagto('VALOR_FPAGTO').Value  := dbValorTotalLiquido.Field.AsCurrency;
  CampoFormaPagto('PAGTO_PRAZO').Value   := FLAG_NAO;
  CampoFormaPagto('CONDICAOPAGTO').Clear;

  if not (DtSrcTabela.DataSet.State in [dsEdit, dsInsert]) then
    DtSrcTabela.DataSet.Edit;

  CampoOS('PAGTO_PRAZO').AsInteger := FLAG_NAO;
end;

procedure TViewOS.DataSetFormaPagtoBeforePost(DataSet: TDataSet);
begin
  // Antigos campos "lookup" do TIBDataSet: agora são colunas do SELECT e precisam ser atualizadas aqui
  CampoFormaPagto('FORMAPAGTODESCRICAO').AsString :=
    VarToStr(cdsFormaPagto.Lookup('COD', CampoFormaPagto('FORMAPAGTO').AsInteger, 'DESCRI'));

  if CampoFormaPagto('CONDICAOPAGTO').IsNull then
    CampoFormaPagto('CONDICAOPAGTODESCRICAO').Clear
  else
    CampoFormaPagto('CONDICAOPAGTODESCRICAO').AsString :=
      VarToStr(cdsCondicaoPagto.Lookup('COND_COD', CampoFormaPagto('CONDICAOPAGTO').AsInteger, 'COND_DESCRICAO_FULL'));

  if ( (CampoFormaPagto('PAGTO_PRAZO').AsInteger = FLAG_SIM) and (CampoOS('PAGTO_PRAZO').AsInteger = FLAG_NAO) ) then
  begin
    if not (DtSrcTabela.DataSet.State in [dsEdit, dsInsert]) then
      DtSrcTabela.DataSet.Edit;

    CampoOS('PAGTO_PRAZO').AsInteger := FLAG_SIM;
  end;
end;

procedure TViewOS.DataSetFormaPagtoNewRecord(DataSet: TDataSet);
begin
  CampoFormaPagto('ANO').Assign( CampoOS('ANO') );
  CampoFormaPagto('CONTROLE').Assign( CampoOS('CONTROLE') );
end;

procedure TViewOS.DataSetEquipamentosNewRecord(DataSet: TDataSet);
begin
  CampoEquipamento('ANO').Assign( CampoOS('ANO') );
  CampoEquipamento('CONTROLE').Assign( CampoOS('CONTROLE') );
  CampoEquipamento('USUARIO').Value   := gUsuarioLogado.Login;
  CampoEquipamento('DEVOLVIDO').Value := 0;
  CampoEquipamento('TECNICO').Clear;
  CampoEquipamento('DATA_ENTREGA').Clear;
  CampoEquipamento('HORA_ENTREGA').Clear;
  CampoEquipamento('ESTADO_ENTREGA').Clear;
  CampoEquipamento('EQUIPAMENTO').Clear;
end;

procedure TViewOS.DataSetServicosNewRecord(DataSet: TDataSet);
begin
  CampoServico('ANO').Assign( CampoOS('ANO') );
  CampoServico('CONTROLE').Assign( CampoOS('CONTROLE') );
  CampoServico('EMPRESA').Assign( CampoOS('EMPRESA') );
  CampoServico('CLIENTE').Assign( CampoOS('CLIENTE') );
  CampoServico('QTDE').Value           := 1;
  CampoServico('CUSTO').Value          := 0.0;
  CampoServico('PUNIT').Value          := 0.0;
  CampoServico('PUNIT_PROMOCAO').Value := 0.0;
  CampoServico('APROVADO').Value       := 0;
  CampoServico('DESCONTO').Value       := 0.0;
  CampoServico('DESCONTO_VALOR').Value := 0.0;
  CampoServico('PFINAL').Value         := 0.0;
  CampoServico('TOTAL_CUSTO').Value    := 0.0;
  CampoServico('TOTAL_BRUTO').Value    := 0.0;
  CampoServico('TOTAL_DESCONTO').Value := 0.0;
  CampoServico('TOTAL_LIQUIDO').Value  := 0.0;
  CampoServico('ALIQUOTA').Value       := 0.0;

  CampoServico('DESCRI').Clear;
  CampoServico('APRESENTACAO').Clear;
  CampoServico('DESCRI_APRESENTACAO').Clear;
  CampoServico('UNP_DESCRICAO').Clear;
  CampoServico('UNP_SIGLA').Clear;
end;

procedure TViewOS.DataSetProdutosNewRecord(DataSet: TDataSet);
begin
  CampoProduto('ANO').Assign( CampoOS('ANO') );
  CampoProduto('CONTROLE').Assign( CampoOS('CONTROLE') );
  CampoProduto('EMPRESA').Assign( CampoOS('EMPRESA') );
  CampoProduto('CLIENTE').Assign( CampoOS('CLIENTE') );
  CampoProduto('QTDE').Value           := 1;
  CampoProduto('CUSTO').Value          := 0.0;
  CampoProduto('PUNIT').Value          := 0.0;
  CampoProduto('PUNIT_PROMOCAO').Value := 0.0;
  CampoProduto('APROVADO').Value       := 0;
  CampoProduto('DESCONTO').Value       := 0.0;
  CampoProduto('DESCONTO_VALOR').Value := 0.0;
  CampoProduto('PFINAL').Value         := 0.0;
  CampoProduto('TOTAL_CUSTO').Value    := 0.0;
  CampoProduto('TOTAL_BRUTO').Value    := 0.0;
  CampoProduto('TOTAL_DESCONTO').Value := 0.0;
  CampoProduto('TOTAL_LIQUIDO').Value  := 0.0;
  CampoProduto('ALIQUOTA').Value       := 0.0;

  CampoProduto('DESCRI').Clear;
  CampoProduto('APRESENTACAO').Clear;
  CampoProduto('DESCRI_APRESENTACAO').Clear;
  CampoProduto('UNP_DESCRICAO').Clear;
  CampoProduto('UNP_SIGLA').Clear;
end;

procedure TViewOS.DataSetTecnicosNewRecord(DataSet: TDataSet);
begin
  CampoTecnico('ANO').Assign( CampoOS('ANO') );
  CampoTecnico('CONTROLE').Assign( CampoOS('CONTROLE') );
  CampoTecnico('USUARIO').Value       := gUsuarioLogado.Login;
  CampoTecnico('DATA_CADASTRO').Value := GetDateDB;
  CampoTecnico('COMISSAO_TIPO_LANC').Value       := 1; // Comissão por valor
  CampoTecnico('COMISSAO_PERCENTUAL').AsCurrency := 0.0;
  CampoTecnico('COMISSAO_VALOR').AsCurrency      := 0.0;
end;

procedure TViewOS.DataSetEventosNewRecord(DataSet: TDataSet);
begin
  CampoEvento('ANO').Assign( CampoOS('ANO') );
  CampoEvento('CONTROLE').Assign( CampoOS('CONTROLE') );
  CampoEvento('USUARIO').Value       := gUsuarioLogado.Login;
  CampoEvento('DATA_CADASTRO').Value := GetDateDB;
  CampoEvento('DATA_EVENTO').Value   := GetDateDB;
  CampoEvento('IMPRIMIR').Value      := 1;
  CampoEvento('TECNICO').Clear;
  CampoEvento('DESCRICAO').Clear;
  CampoEvento('EVENTO').Clear;
end;

procedure TViewOS.dbgTitulosKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
var
  CxAno    ,
  CxNumero ,
  CxContaCorrente,
  MovAno    ,
  MovNumero : Integer;
  DataPagto : TDateTime;
begin
  if (Shift = [ssCtrl]) and (Key = 46) Then
  begin
    if ( UpperCase(Trim(CampoTitulo('BAIXADO_').AsString)) <> 'X' ) then
      Exit;

    // Diretoria, Gerente Financeiro, Gerente ADM, Masterdados

    if not GetPermissaoRotinaInterna(Sender, True) then
      Abort;

    if ( dtsTitulos.DataSet.RecordCount > 0 ) then
    begin
      CxAno    := 0;
      CxNumero := 0;
      CxContaCorrente := 0;

      if ( fdQryFormaPagto.Locate('cod', CampoTitulo('FORMA_PAGTO').AsInteger, []) ) then
        if ( fdQryFormaPagto.FieldByName('Conta_corrente').AsInteger > 0 ) then
          if ( not CaixaAberto(CampoOS('EMPRESA').AsString, GetUserApp, GetDateDB, CampoTitulo('FORMA_PAGTO').AsInteger, CxAno, CxNumero, CxContaCorrente) ) then
          begin
            ShowWarning('Não existe caixa aberto para o usuário na forma de pagamento deste movimento.');
            Exit;
          end;

      MovAno    := CampoTitulo('ANOLANC').AsInteger;
      MovNumero := CampoTitulo('NUMLANC').AsInteger;
      DataPagto := CampoTitulo('DTREC').AsDateTime;

      if ShowConfirm('Confirma a remoção do(s) registro(s) de baixa(s) do título selecionado?') then
      begin

        with DMBusiness, fdQryBusca do
        begin
          Close;
          SQL.Clear;
          SQL.Add('Delete from TBCONTREC_BAIXA');
          SQL.Add('where ANOLANC = ' + CampoTitulo('ANOLANC').AsString);
          SQL.Add('  and NUMLANC = ' + CampoTitulo('NUMLANC').AsString);
          ExecSQL;

          CommitTransaction;
        end;

        with DMBusiness, fdQryBusca do
        begin
          Close;
          SQL.Clear;
          SQL.Add('Update TBCONTREC Set Baixado = 0, Historic = '''', Dtrec = null, Docbaix = null, Tippag = null, Valorrectot = null');
          SQL.Add('where ANOLANC = ' + CampoTitulo('ANOLANC').AsString);
          SQL.Add('  and NUMLANC = ' + CampoTitulo('NUMLANC').AsString);
          ExecSQL;

          CommitTransaction;
        end;

        AbrirTabelaTitulos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );

        if ( CxContaCorrente > 0 ) then
          GerarSaldoContaCorrente(CxContaCorrente, DataPagto);

        ShowInformation('Registro(s) de baixa(s) de título removido(s) com sucesso.');
      end;
    end;
  end;
end;

procedure TViewOS.dbgFormaPagtoEnter(Sender: TObject);
begin
  if ( dtsOSFormaPagto.DataSet.State in [dsEdit, dsInsert] ) then
    dtsOSFormaPagto.DataSet.Post;
end;

procedure TViewOS.dbgFormaPagtoKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
var
  cAPagar : Currency;
  iFormPG : Integer;
begin
  // Inserir

  if (Shift = [ssCtrl]) and (Key = VK_INSERT) Then
  begin
    if not dtsOSFormaPagto.AutoEdit then
      Exit;

    cAPagar := GetTotalValorServicos;
    cAPagar := cAPagar - GetTotalValorFormaPagto;

    dtsOSFormaPagto.DataSet.Append;
    CampoFormaPagto('FORMAPAGTO').Clear;
    CampoFormaPagto('CONDICAOPAGTO').Clear;
    CampoFormaPagto('VALOR_FPAGTO').Value := cAPagar;
    CampoFormaPagto('PAGTO_PRAZO').Value  := FLAG_NAO;

    if InserirFormaPagto(Self, cAPagar) then
      dtsOSFormaPagto.DataSet.Post
    else
      dtsOSFormaPagto.DataSet.Cancel;
  end
  else

  // Editar

  if (Shift = [ssCtrl]) and (Key = VK_RETURN) Then
  begin
    if not dtsOSFormaPagto.AutoEdit then
      Exit;

    iFormPG := CampoFormaPagto('FORMAPAGTO').AsInteger;

    cAPagar := GetTotalValorServicos;
    cAPagar := cAPagar + CampoFormaPagto('VALOR_FPAGTO').AsCurrency;
    cAPagar := cAPagar - GetTotalValorFormaPagto;

    dtsOSFormaPagto.DataSet.Locate('FORMAPAGTO', iFormPG, []);
    dtsOSFormaPagto.DataSet.Edit;

    if ( cAPagar > 0.0 ) then
      CampoFormaPagto('VALOR_FPAGTO').Value := cAPagar;

    if InserirFormaPagto(Self, cAPagar) then
      dtsOSFormaPagto.DataSet.Post
    else
      dtsOSFormaPagto.DataSet.Cancel;
  end
  else

  // Excluir Tudo e reiniciar forma de pagamento

  if (Shift = [ssCtrl]) and (Key = VK_DELETE) Then
  begin
    if not dtsOSFormaPagto.AutoEdit then
      Exit;
      
    if ShowConfirm('Deseja zerar as formas/condições de pagamento e colocar a forma/condição de pagamento padrão?') then
      ZerarFormaPagto;
  end;
end;

procedure TViewOS.DataSetOSNewRecord(DataSet: TDataSet);
begin
  CampoOS('DATA_CADASTRO').Value := GetDateTimeDB;
  CampoOS('DATA_EMISSAO').Value  := GetDateDB;
  CampoOS('EMPRESA').Value       := gUsuarioLogado.Empresa;
  CampoOS('NFS_CNAE').Value      := GetCnaeEmpresa(gUsuarioLogado.Empresa);
  CampoOS('STATUS').Value        := STATUS_OS_EDT;
  CampoOS('USUARIO').Value       := gUsuarioLogado.Login;
  // O valor total de custo da OS é atualizado via trigger
  CampoOS('TOTAL_CUSTO').Value    := 0;
  CampoOS('TOTAL_SERVICO').Value  := 0;
  CampoOS('TOTAL_PRODUTO').Value  := 0;
  CampoOS('TOTAL_DESCONTOS_SERVICOS').Value  := 0;
  CampoOS('TOTAL_DESCONTOS_PRODUTOS').Value  := 0;
  CampoOS('TOTAL_APROVADO_SERVICO').Value    := 0;
  CampoOS('TOTAL_APROVADO_PRODUTO').Value    := 0;
  CampoOS('TOTAL_DESCONTOS').Value  := 0;
  CampoOS('TOTAL_OS').Value         := 0;
  CampoOS('TOTAL_BRUTO').Value      := 0;
  CampoOS('TOTAL_LIQUIDO').Value    := 0;
  CampoOS('PAGTO_PRAZO').Value      := FLAG_NAO;
  CampoOS('NFS_ENVIADA').Value      := 0;


  if ( gUsuarioLogado.Vendedor > 0 ) then
    CampoOS('VENDEDOR').Value := gUsuarioLogado.Vendedor
  else
    CampoOS('VENDEDOR').Clear;

  CampoOS('CLIENTE').Value  := CONSUMIDOR_FINAL_CODIGO;
  CampoOS('NOME').Value     := CONSUMIDOR_FINAL_NOME;
  CampoOS('NOMEFANT').Value := CONSUMIDOR_FINAL_NOME;
  CampoOS('CNPJ').Value     := CONSUMIDOR_FINAL_CNPJ;

  if (AnsiUpperCase(Trim(CampoOS('NOME').AsString)) <> CONSUMIDOR_FINAL_NOME) then
  begin
    CampoOS('CLIENTE').Clear;
    CampoOS('NOME').Clear;
    CampoOS('NOMEFANT').Clear;
    CampoOS('CNPJ').Clear;
  end;

  CampoOS('NFS_SERIE').Clear;
  CampoOS('NFS_NUMERO').Clear;
  CampoOS('NFS_LOTE').Clear;
  CampoOS('NFS_DATAEMISSAO').Clear;
  CampoOS('NFS_HORAEMISSAO').Clear;
  CampoOS('NFS_CNAE').Clear;
  CampoOS('NFS_NCM').Clear;
  CampoOS('NFS_DESCRICAO_SERVICO').Clear;
end;

function TViewOS.GetTotalValorFormaPagto: Currency;
var
  cReturn : Currency;
begin
  cReturn := 0;

  with dtsOSFormaPagto.DataSet do
  begin
    DisableControls;

    if (State in [dsEdit, dsInsert]) then
      Post;


    First;
    while not Eof do
    begin
      cReturn := cReturn + CampoFormaPagto('VALOR_FPAGTO').AsCurrency;
      Next;
    end;
    First;

    EnableControls;
  end;
  Result := cReturn;
end;

procedure TViewOS.OpcoesImprimirClick(Sender: TObject);
begin
  ppImprimir.Popup(btbtnLista.ClientOrigin.X, btbtnLista.ClientOrigin.Y + btbtnLista.Height);
end;

procedure TViewOS.btbtnListaClick(Sender: TObject);
begin
  inherited;
  OpcoesImprimirClick(Sender);
end;

procedure TViewOS.DataSetOSAfterScroll(DataSet: TDataSet);
begin
  HabilitarDesabilitar_Btns;
end;

procedure TViewOS.dtsOSEquipamentosStateChange(Sender: TObject);
begin
  FiltrarTecnicosChange(Sender);

  BtnEquipamentoInserir.Enabled    := ( dtsOSEquipamentos.AutoEdit and (dtsOSEquipamentos.DataSet.State = dsBrowse) );
  BtnEquipamentoEditar.Enabled     := ( dtsOSEquipamentos.AutoEdit and (dtsOSEquipamentos.DataSet.State = dsBrowse) and (dtsOSEquipamentos.DataSet.RecordCount > 0) );
  BtnEquipamentoExcluir.Enabled    := ( dtsOSEquipamentos.AutoEdit and (dtsOSEquipamentos.DataSet.State = dsBrowse) and (dtsOSEquipamentos.DataSet.RecordCount > 0) );
  BtnEquipamentoSalvar.Enabled     := ( dtsOSEquipamentos.DataSet.State in [dsEdit, dsInsert] );
  BtnEquipamentoDevolver.Enabled   := ( dtsOSEquipamentos.AutoEdit and (dtsOSEquipamentos.DataSet.State = dsBrowse) and (dtsOSEquipamentos.DataSet.RecordCount > 0) and (CampoEquipamento('DEVOLVIDO').AsInteger = 0) );
  dbEquipamentoObservacao.ReadOnly := ( CampoEquipamento('DEVOLVIDO').AsInteger = 1 );

  if ( dtsOSEquipamentos.DataSet.State in [dsEdit, dsInsert] ) then
    if ( pgcServicoDetalhe.ActivePage = TbsEquipamento ) then
      if ( dbEquimanetoDescricao.Visible and dbProduto.Enabled ) then
        dbEquimanetoDescricao.SetFocus;
end;

procedure TViewOS.dtsOSServicosStateChange(Sender: TObject);
begin
  BtnServicoInserir.Enabled := ( dtsOSServicos.AutoEdit and (dtsOSServicos.DataSet.State = dsBrowse) );
  BtnServicoEditar.Enabled  := ( dtsOSServicos.AutoEdit and (dtsOSServicos.DataSet.State = dsBrowse) and (dtsOSServicos.DataSet.RecordCount > 0) );
  BtnServicoExcluir.Enabled := ( dtsOSServicos.AutoEdit and (dtsOSServicos.DataSet.State = dsBrowse) and (dtsOSServicos.DataSet.RecordCount > 0) );
  BtnServicoSalvar.Enabled  := ( dtsOSServicos.DataSet.State in [dsEdit, dsInsert] );

  BtnServicoAprovar.Enabled := ( dtsOSServicos.AutoEdit and (dtsOSServicos.DataSet.State = dsBrowse) and (dtsOSServicos.DataSet.RecordCount > 0) );

  if ( dtsOSServicos.DataSet.State in [dsEdit, dsInsert] ) then
    if ( pgcServicoDetalhe.ActivePage = TbsServicoARealizar ) then
      if ( pgcServicoProduto.ActivePage = TbsServico ) then
        if ( dbServico.Visible and dbServico.Enabled ) then
          dbServico.SetFocus;
end;

procedure TViewOS.dtsOSProdutosStateChange(Sender: TObject);
begin
  BtnProdutoInserir.Enabled := ( dtsOSProdutos.AutoEdit and (dtsOSProdutos.DataSet.State = dsBrowse) );
  BtnProdutoEditar.Enabled  := ( dtsOSProdutos.AutoEdit and (dtsOSProdutos.DataSet.State = dsBrowse) and (dtsOSProdutos.DataSet.RecordCount > 0) );
  BtnProdutoExcluir.Enabled := ( dtsOSProdutos.AutoEdit and (dtsOSProdutos.DataSet.State = dsBrowse) and (dtsOSProdutos.DataSet.RecordCount > 0) );
  BtnProdutoSalvar.Enabled  := ( dtsOSProdutos.DataSet.State in [dsEdit, dsInsert] );

  BtnProdutoAprovar.Enabled := ( dtsOSProdutos.AutoEdit and (dtsOSProdutos.DataSet.State = dsBrowse) and (dtsOSProdutos.DataSet.RecordCount > 0) );

  if ( dtsOSProdutos.DataSet.State in [dsEdit, dsInsert] ) then
    if ( pgcServicoDetalhe.ActivePage = TbsServicoARealizar ) then
      if ( pgcServicoProduto.ActivePage = TbsProduto ) then
        if ( dbProduto.Visible and dbProduto.Enabled ) then
          dbProduto.SetFocus;
end;

procedure TViewOS.dtsOSTecnicosStateChange(Sender: TObject);
begin
  FiltrarTecnicosChange(Sender);

  BtnTecnicoInserir.Enabled := ( dtsOSTecnicos.AutoEdit and (dtsOSTecnicos.DataSet.State = dsBrowse) );
  BtnTecnicoEditar.Enabled  := ( dtsOSTecnicos.AutoEdit and (dtsOSTecnicos.DataSet.State = dsBrowse) and (dtsOSTecnicos.DataSet.RecordCount > 0) );
  BtnTecnicoExcluir.Enabled := ( dtsOSTecnicos.AutoEdit and (dtsOSTecnicos.DataSet.State = dsBrowse) and (dtsOSTecnicos.DataSet.RecordCount > 0) );
  BtnTecnicoSalvar.Enabled  := ( dtsOSTecnicos.DataSet.State in [dsEdit, dsInsert] );

  if ( dtsOSTecnicos.DataSet.State in [dsEdit, dsInsert] ) then
    if ( pgcServicoDetalhe.ActivePage = TbsServicoARealizar ) then
      if ( pgcServicoProduto.ActivePage = TbsTecnico ) then
        if ( dbTecnico.Visible and dbTecnico.Enabled ) then
          dbTecnico.SetFocus;

  dbTecnico.ReadOnly := (dtsOSTecnicos.DataSet.State = dsEdit);
  
  BtnTecnicoAtualizarComissao.Enabled :=
    Assigned(DtSrcTabela.DataSet) and DtSrcTabela.DataSet.Active
    and (CampoOS('ANO').AsInteger > 0) and (CampoOS('STATUS').AsInteger >= STATUS_OS_APR) and (CampoOS('STATUS').AsInteger <= STATUS_OS_FAT)
    and (dtsOSTecnicos.DataSet.State = dsBrowse)
    and (dtsOSTecnicos.DataSet.RecordCount > 0);
end;

procedure TViewOS.dtsOSEventosStateChange(Sender: TObject);
begin
  FiltrarTecnicosChange(Sender);

  BtnEventoInserir.Enabled  := ( dtsOSEventos.AutoEdit and (dtsOSEventos.DataSet.State = dsBrowse) );
  BtnEventoEditar.Enabled   := ( dtsOSEventos.AutoEdit and (dtsOSEventos.DataSet.State = dsBrowse) and (dtsOSEventos.DataSet.RecordCount > 0) );
  BtnEventoCancelar.Enabled := ( dtsOSEventos.DataSet.State in [dsEdit, dsInsert] );
  BtnEventoSalvar.Enabled   := ( dtsOSEventos.DataSet.State in [dsEdit, dsInsert] );

  if ( dtsOSEventos.DataSet.State in [dsEdit, dsInsert] ) then
    if ( pgcServicoDetalhe.ActivePage = TbsEvento ) then
      if ( dbEventoData.Visible and dbEventoData.Enabled ) then
        dbEventoData.SetFocus;
end;

procedure TViewOS.BtnEquipamentoInserirClick(Sender: TObject);
begin
  if ( dtsOSEquipamentos.DataSet.Active ) then
  begin
    dtsOSEquipamentos.DataSet.Append;

    if ( dbEquimanetoDescricao.Visible and dbEquimanetoDescricao.Enabled ) then
      dbEquimanetoDescricao.SetFocus;
  end;
end;

procedure TViewOS.BtnEquipamentoEditarClick(Sender: TObject);
begin
  if ( dtsOSEquipamentos.DataSet.RecordCount > 0 ) then
  begin
    if CampoOS('STATUS').AsInteger > STATUS_OS_ABR then
    begin
      ShowWarning('Este registro não poderá ser mais alterado');
      Abort;
    end;

    dtsOSEquipamentos.DataSet.Edit;

    if ( dbEquimanetoDescricao.Visible and dbEquimanetoDescricao.Enabled ) then
      dbEquimanetoDescricao.SetFocus;
  end;
end;

procedure TViewOS.BtnEquipamentoExcluirClick(Sender: TObject);
var
  SQLDeleteEquipamento : TStringList;
begin
  if ( dtsOSEquipamentos.DataSet.RecordCount > 0 ) then
  begin
    if CampoOS('STATUS').AsInteger > STATUS_OS_ABR then
    begin
      ShowWarning('Este registro não poderá ser mais excluído');
      Abort;
    end;

    if ( ShowConfirm('Deseja excluir o ítem selecionado?') ) then
    try
      SQLDeleteEquipamento := TStringList.Create;
      SQLDeleteEquipamento.Clear;

      SQLDeleteEquipamento.Add('Delete from TBCLIENTE_EQUIPAMENTO e');
      SQLDeleteEquipamento.Add('where e.codigo = ' + CampoEquipamento('EQUIPAMENTO').AsString);
      SQLDeleteEquipamento.Add('  and e.codigo not in (');
      SQLDeleteEquipamento.Add('    Select');
      SQLDeleteEquipamento.Add('      o.equipamento');
      SQLDeleteEquipamento.Add('    from TBOS_EQUIPAMENTO o');
      SQLDeleteEquipamento.Add('    where not (o.ano = ' + CampoEquipamento('ANO').AsString + ' and o.controle = ' + CampoEquipamento('CONTROLE').AsString + ')');
      SQLDeleteEquipamento.Add('  )');

      dtsOSEquipamentos.DataSet.Delete;
    finally
      SQLDeleteEquipamento.Free;
    end;
  end;
end;

procedure TViewOS.BtnEquipamentoSalvarClick(Sender: TObject);
begin
  if ( dtsOSEquipamentos.DataSet.State in [dsEdit, dsInsert] ) then
  begin

    if ( CampoEquipamento('EQUIPAMENTO').AsInteger = 0 ) then
    begin
      ShowWarning('Favor informar/selecionar o equipamento do cliente.');
      dbEquimanetoDescricao.SetFocus;
    end
    else
    if ( pnlEquipamentoEntrega.Visible and (CampoEquipamento('TECNICO').AsInteger = 0) ) then
    begin
      ShowWarning('Favor selecionar a pessoa responsável pela devolução do ítem ao cliente.');
      dbEquipamentoTecnicoEntrega.SetFocus;
    end
    else
    begin
      dtsOSEquipamentos.DataSet.Post;

      if BtnEquipamentoInserir.Visible and BtnEquipamentoInserir.Enabled and (CampoOS('STATUS').AsInteger < STATUS_OS_AVL) then
        BtnEquipamentoInserir.SetFocus
      else
        dbgEquipamentos.SetFocus;  
    end;
  end;
end;

procedure TViewOS.BtnEquipamentoDevolverClick(Sender: TObject);
begin
  if ( dtsOSEquipamentos.DataSet.RecordCount > 0 ) then
  begin
    dtsOSEquipamentos.DataSet.Edit;
    CampoEquipamento('DEVOLVIDO').Value    := 1;
    CampoEquipamento('DATA_ENTREGA').Value := GetDateDB;
    CampoEquipamento('HORA_ENTREGA').Value := GetDateDB;
    CampoEquipamento('TECNICO').Value      := gUsuarioLogado.Vendedor;

    pnlEquipamentoEntrega.Visible := True;
    if ( dbEquipamentoTecnicoEntrega.Visible and dbEquipamentoTecnicoEntrega.Enabled ) then
      dbEquipamentoTecnicoEntrega.SetFocus;
  end;
end;

procedure TViewOS.dbEquimanetoDescricaoButtonClick(Sender: TObject);
var
  aEquip : TEquipamentoCliente;
begin
  if ( CampoOS('CLIENTE').AsInteger = 0 ) then
  begin
    ShowWarning('Favor selecionar o cliente para a OS.');
    dbCliente.SetFocus;
    Abort;
  end;

  if ( dtsOSEquipamentos.DataSet.State in [dsEdit, dsInsert] ) then
    if SelecionarEquipamento(Self, CampoOS('CLIENTE').AsInteger, aEquip) then
    begin
      CampoEquipamento('EQUIPAMENTO').AsInteger := aEquip.Codigo;
      CampoEquipamento('TIPO').AsString         := aEquip.TipoDescr;
      CampoEquipamento('DESCRICAO').AsString    := aEquip.Descricao;
      CampoEquipamento('MARCA').AsString        := aEquip.Marca;
      CampoEquipamento('MODELO').AsString       := aEquip.Modelo;
      CampoEquipamento('REFERENCIA').AsString   := aEquip.Referencia;
      CampoEquipamento('SERIAL').AsString       := aEquip.Serial;

      if not (DtSrcTabela.DataSet.State in [dsEdit, dsInsert]) then
        DtSrcTabela.DataSet.Edit;

      CampoOS('CLIENTE').AsInteger := aEquip.Cliente;
      CampoOS('NOME').AsString     := GetClienteNome(aEquip.Cliente);
      CampoOS('NOMEFANT').AsString := GetClienteNome(aEquip.Cliente);
      CampoOS('CNPJ').AsString     := GetClienteCnpfCpf(aEquip.Cliente);
    end;
end;

procedure TViewOS.dbClienteButtonClick(Sender: TObject);
var
  iCodigo : Integer;
  sCNPJ ,
  sIE   ,
  sNome : String;
  bBloqueado : Boolean;
  sBloqueado : String;
begin
  if ( DtSrcTabela.DataSet.State in [dsEdit, dsInsert] ) then
    if ( SelecionarCliente(Self, iCodigo, sCNPJ, sIE, sNome, bBloqueado, sBloqueado) ) then
    begin
      if bBloqueado then
      begin
        ShowWarning('Cliente selecionado se encontra bloqueado!' + #13#13 + 'Motivo:' + #13 + sBloqueado);

        CampoOS('BLOQUEADO').AsInteger       := 1;
        CampoOS('BLOQUEADO_MOTIVO').AsString := sBloqueado;
      end
      else
      begin
        CampoOS('BLOQUEADO').AsInteger       := 0;
        CampoOS('BLOQUEADO_MOTIVO').AsString := EmptyStr;
      end;

      CampoOS('CLIENTE').AsInteger := iCodigo;
      CampoOS('CNPJ').AsString     := sCNPJ;
      CampoOS('NOME').AsString     := sNome;
      CampoOS('NOMEFANT').AsString := sNome;

      CampoOS('DADOS_ENTREGA').AsString :=
        '* Responsável pelo(s) serviço(s)..: ' + #13 +
        '* Endereço de entrega/realização..: ' + #13 + GetClienteEndereco(CampoOS('CLIENTE').AsInteger, True);
    end;
end;

procedure TViewOS.dbCnaeButtonClick(Sender: TObject);
var
  sCodigo    ,
  sDescricao : String;
begin
  if ( DtSrcTabela.DataSet.State in [dsEdit, dsInsert] ) then
    if ( SelecionarCNAE(Self, sCodigo, sDescricao) ) then
      CampoOS('NFS_CNAE').AsString := sCodigo;
end;


procedure TViewOS.dbNCMButtonClick(Sender: TObject);
var
  iIndice    : Integer;
  sCodigo    ,
  sDescricao : String;
begin
  if ( DtSrcTabela.DataSet.State in [dsEdit, dsInsert] ) then
    if ( SelecionarCodigoIBPT(Self, tIbptServicos, iIndice, sCodigo, sDescricao) ) then
      CampoOS('NFS_NCM').AsString := sCodigo;
end;

procedure TViewOS.BtnServicoInserirClick(Sender: TObject);
var
  iSequencial : Integer;
begin
  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  if ( dtsOSServicos.DataSet.Active ) then
  begin
    GerarSequencial(dtsOSServicos.DataSet, 'SEQ', iSequencial);

    dtsOSServicos.DataSet.Append;
    CampoServico('SEQ').Value := iSequencial;

    if ( dbServico.Visible and dbServico.Enabled ) then
      dbServico.SetFocus;
  end;
end;

procedure TViewOS.BtnServicoEditarClick(Sender: TObject);
begin
  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  if ( dtsOSServicos.DataSet.RecordCount > 0 ) then
  begin
    dtsOSServicos.DataSet.Edit;

    if ( dbServico.Visible and dbServico.Enabled ) then
      dbServico.SetFocus;
  end;
end;

procedure TViewOS.BtnServicoExcluirClick(Sender: TObject);

  procedure GetToTais(var pTotalBruto, pDescontos, pTotalLiquido : Currency);
  var
    Item : Integer;
  begin
    // Varrer Serviços
    Item          := CampoServico('SEQ').AsInteger;
    pTotalBruto   := 0.0;
    pDescontos    := 0.0;
    pTotalLiquido := 0.0;

    dtsOSServicos.DataSet.First;

    while not dtsOSServicos.DataSet.Eof do
    begin
      pTotalBruto   := pTotalBruto   + CampoServico('TOTAL_BRUTO').AsCurrency;
      pDescontos    := pDescontos    + CampoServico('TOTAL_DESCONTO').AsCurrency;
      pTotalLiquido := pTotalLiquido + CampoServico('TOTAL_LIQUIDO').AsCurrency;

      dtsOSServicos.DataSet.Next;
    end;

    dtsOSServicos.DataSet.Locate('SEQ', Item, []);

    // Varrer Produtos
    Item := CampoProduto('SEQ').AsInteger;

    dtsOSProdutos.DataSet.First;

    while not dtsOSProdutos.DataSet.Eof do
    begin
      pTotalLiquido := pTotalLiquido + CampoProduto('TOTAL_LIQUIDO').AsCurrency;

      dtsOSProdutos.DataSet.Next;
    end;

    dtsOSProdutos.DataSet.Locate('SEQ', Item, []);
  end;

var
  cDescontos    ,
  cTotalBruto   ,
  cTotalLiquido : Currency;
begin
  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  if ( dtsOSServicos.DataSet.RecordCount > 0 ) then
    if ( ShowConfirm('Deseja excluir o ítem selecionado?') ) then
    begin
      dtsOSServicos.DataSet.Delete;

      GetToTais(cTotalBruto, cDescontos, cTotalLiquido);

      if not (DtSrcTabela.DataSet.State in [dsEdit, dsInsert]) then
        DtSrcTabela.DataSet.Edit;

      CampoOS('TOTAL_SERVICO').AsCurrency            := cTotalBruto;
      CampoOS('TOTAL_DESCONTOS_SERVICOS').AsCurrency := cDescontos;

      // O valor total de custo da OS é atualizado via trigger
      CampoOS('TOTAL_BRUTO').AsCurrency     := CampoOS('TOTAL_SERVICO').AsCurrency + CampoOS('TOTAL_PRODUTO').AsCurrency;
      CampoOS('TOTAL_DESCONTOS').AsCurrency := CampoOS('TOTAL_DESCONTOS_SERVICOS').AsCurrency + CampoOS('TOTAL_DESCONTOS_PRODUTOS').AsCurrency;
      CampoOS('TOTAL_LIQUIDO').AsCurrency   := CampoOS('TOTAL_BRUTO').AsCurrency - CampoOS('TOTAL_DESCONTOS').AsCurrency;
      CampoOS('TOTAL_OS').AsCurrency        := cTotalLiquido;

      if ( CampoOS('TOTAL_SERVICO').AsCurrency < 0 ) then
        CampoOS('TOTAL_SERVICO').AsCurrency := 0;

      if ( CampoOS('TOTAL_DESCONTOS_SERVICOS').AsCurrency < 0 ) then
        CampoOS('TOTAL_DESCONTOS_SERVICOS').AsCurrency := 0;

      if ( CampoOS('TOTAL_OS').AsCurrency < 0 ) then
        CampoOS('TOTAL_OS').AsCurrency := 0;

      if ( CampoOS('TOTAL_BRUTO').AsCurrency < 0 ) then
        CampoOS('TOTAL_BRUTO').AsCurrency := 0;

      if ( CampoOS('TOTAL_DESCONTOS').AsCurrency < 0 ) then
        CampoOS('TOTAL_DESCONTOS').AsCurrency := 0;

      if ( CampoOS('TOTAL_LIQUIDO').AsCurrency < 0 ) then
        CampoOS('TOTAL_LIQUIDO').AsCurrency := 0;
    end;
end;

procedure TViewOS.BtnServicoSalvarClick(Sender: TObject);

  procedure GetTotais(var pTotalBruto, pDescontos, pTotalLiquido : Currency);
  var
    Item : Integer;
  begin
    // Varrer Serviços
    Item          := CampoServico('SEQ').AsInteger;
    pTotalBruto   := 0.0;
    pDescontos    := 0.0;
    pTotalLiquido := 0.0;

    dtsOSServicos.DataSet.DisableControls;
    dtsOSServicos.DataSet.First;

    while not dtsOSServicos.DataSet.Eof do
    begin
      pTotalBruto   := pTotalBruto   + CampoServico('TOTAL_BRUTO').AsCurrency;
      pDescontos    := pDescontos    + CampoServico('TOTAL_DESCONTO').AsCurrency;
      pTotalLiquido := pTotalLiquido + CampoServico('TOTAL_LIQUIDO').AsCurrency;

      dtsOSServicos.DataSet.Next;
    end;

    dtsOSServicos.DataSet.Locate('SEQ', Item, []);
    dtsOSServicos.DataSet.EnableControls;

    // Varrer Produtos
    Item := CampoProduto('SEQ').AsInteger;

    dtsOSProdutos.DataSet.DisableControls;
    dtsOSProdutos.DataSet.First;

    while not dtsOSProdutos.DataSet.Eof do
    begin
      pTotalLiquido := pTotalLiquido + CampoProduto('TOTAL_LIQUIDO').AsCurrency;

      dtsOSProdutos.DataSet.Next;
    end;

    dtsOSProdutos.DataSet.Locate('SEQ', Item, []);
    dtsOSProdutos.DataSet.EnableControls;
  end;

var
  cDescontos    ,
  cTotalBruto   ,
  cTotalLiquido : Currency;
begin
  if ( dtsOSServicos.DataSet.State in [dsEdit, dsInsert] ) then
  begin

    if ( CampoServico('SERVICO').AsInteger = 0 ) then
    begin
      ShowWarning('Favor informar/selecionar o Serviço.');
      dbServico.SetFocus;
    end
    else
    if ( CampoServico('QTDE').AsCurrency <= 0 ) then
    begin
      ShowWarning('Favor informar a Quantidade.');
      dbServicoQuantidade.SetFocus;
    end
    else
    if ( CampoServico('PUNIT').AsCurrency < 0 ) then
    begin
      ShowWarning('Favor informar o Valor Unitário.');
      dbServicoValorUnit.SetFocus;
    end
    else
//    if ( (CampoServico('DESCONTO').AsCurrency < 0) or (CampoServico('DESCONTO').AsCurrency > 100) ) then
//    begin
//      ShowWarning('Percentual de desconto inválido.');
//      dbServicoDesconto.SetFocus;
//    end
//    else
    if ( (CampoServico('DESCONTO').AsCurrency > GetLimiteDescontoUser) and (CampoServico('PUNIT_PROMOCAO').AsCurrency = 0) ) then
    begin
      ShowWarning('Limite de Desconto = ' + FormatFloat('0.00', GetLimiteDescontoUser) + '%');
      dbServicoDesconto.SetFocus;
    end
    else
    begin
      if ( CampoServico('DESCONTO').AsCurrency < 0 ) then
      begin
        CampoServico('DESCONTO').AsCurrency       := 0.0;
        CampoServico('DESCONTO_VALOR').AsCurrency := 0.0;
      end;

      dtsOSServicos.DataSet.Post;

      GetTotais(cTotalBruto, cDescontos, cTotalLiquido);

      if not (DtSrcTabela.DataSet.State in [dsEdit, dsInsert]) then
        DtSrcTabela.DataSet.Edit;

      CampoOS('TOTAL_SERVICO').AsCurrency            := cTotalBruto;
      CampoOS('TOTAL_DESCONTOS_SERVICOS').AsCurrency := cDescontos;

      // O valor total de custo da OS é atualizado via trigger
      CampoOS('TOTAL_BRUTO').AsCurrency     := CampoOS('TOTAL_SERVICO').AsCurrency + CampoOS('TOTAL_PRODUTO').AsCurrency;
      CampoOS('TOTAL_DESCONTOS').AsCurrency := CampoOS('TOTAL_DESCONTOS_SERVICOS').AsCurrency + CampoOS('TOTAL_DESCONTOS_PRODUTOS').AsCurrency;
      CampoOS('TOTAL_LIQUIDO').AsCurrency   := CampoOS('TOTAL_BRUTO').AsCurrency - CampoOS('TOTAL_DESCONTOS').AsCurrency;
      CampoOS('TOTAL_OS').AsCurrency        := cTotalLiquido;

      if ( CampoOS('TOTAL_SERVICO').AsCurrency < 0 ) then
        CampoOS('TOTAL_SERVICO').AsCurrency := 0;

      if ( CampoOS('TOTAL_DESCONTOS_SERVICOS').AsCurrency < 0 ) then
        CampoOS('TOTAL_DESCONTOS_SERVICOS').AsCurrency := 0;

      if ( CampoOS('TOTAL_OS').AsCurrency < 0 ) then
        CampoOS('TOTAL_OS').AsCurrency := 0;

      if ( CampoOS('TOTAL_BRUTO').AsCurrency < 0 ) then
        CampoOS('TOTAL_BRUTO').AsCurrency := 0;

      if ( CampoOS('TOTAL_DESCONTOS').AsCurrency < 0 ) then
        CampoOS('TOTAL_DESCONTOS').AsCurrency := 0;

      if ( CampoOS('TOTAL_LIQUIDO').AsCurrency < 0 ) then
        CampoOS('TOTAL_LIQUIDO').AsCurrency := 0;

      if BtnServicoInserir.Visible and BtnServicoInserir.Enabled then
        BtnServicoInserir.SetFocus;
    end;
  end;
end;

procedure TViewOS.CarregarDadosEmpresa(const pEmpresa,
  pTituloRelatorio: String);
begin
  try
    DMNFe.AbrirEmitente(pEmpresa);
    DMBusiness.ConfigurarEmail(pEmpresa, EmptyStr, pTituloRelatorio, EmptyStr);
  except
  end;
end;

procedure TViewOS.CarregarDadosServicoProduto(const pDataSet : TDataSet;
  pCodigo: String; pTipo: TAliquota; const ApenasValidar: Boolean = FALSE);
begin
  if ( (Trim(pCodigo) = EmptyStr) or (pCodigo = '0') ) then
  begin
    if ( pTipo = taISS ) then
      ShowWarning('Favor informar o código do serviço')
    else
    if ( pTipo = taICMS ) then
      ShowWarning('Favor informar o código do produto');

    Exit;
  end;

  if ( not pDataSet.Active ) then
    Exit
  else
  if ( pDataSet.State in [dsEdit, dsInsert] ) then
  begin
    with fdQryServicoProduto do
    begin
      Close;
      ParamByName('codigo').AsInteger := StrToInt(pCodigo);;
      ParamByName('tipo').AsInteger   := Ord(pTipo);
      Open;

      if not ApenasValidar then
        if (RecordCount > 0) then
        begin

          pDataSet.FieldByName('DESCRI').AsString              := FieldByName('descri').AsString;
          pDataSet.FieldByName('DESCRI_APRESENTACAO').AsString := FieldByName('descri_apresentacao').AsString;
          pDataSet.FieldByName('UNIDADE').AsInteger            := FieldByName('codunidade').AsInteger;
          pDataSet.FieldByName('UNP_SIGLA').AsString           := FieldByName('unp_sigla').AsString;
          pDataSet.FieldByName('CUSTO').AsCurrency             := FieldByName('customedio').AsCurrency;
          pDataSet.FieldByName('PUNIT').AsCurrency             := IfThen(FieldByName('preco').AsCurrency > 0.0, FieldByName('preco').AsCurrency, FieldByName('customedio').AsCurrency);
          pDataSet.FieldByName('PUNIT_PROMOCAO').AsCurrency    := FieldByName('preco_Promocao').AsCurrency;
          pDataSet.FieldByName('ALIQUOTA').AsCurrency          := FieldByName('aliquota').AsCurrency;

          if ( pDataSet.FieldByName('PUNIT_PROMOCAO').AsCurrency > 0 ) then
          begin
            pDataSet.FieldByName('DESCONTO_VALOR').AsCurrency := pDataSet.FieldByName('PUNIT').AsCurrency - pDataSet.FieldByName('PUNIT_PROMOCAO').AsCurrency;
            pDataSet.FieldByName('DESCONTO').AsCurrency       := pDataSet.FieldByName('DESCONTO_VALOR').AsCurrency / pDataSet.FieldByName('PUNIT').AsCurrency * 100;
          end;

          if ( pTipo = taISS ) then
          begin
            pDataSet.FieldByName('SERVICO').AsString := FieldByName('cod').AsString;

            dbServicoDesconto.ReadOnly      := (pDataSet.FieldByName('PUNIT_PROMOCAO').AsCurrency > 0);
            dbServicoTotalDesconto.ReadOnly := (pDataSet.FieldByName('PUNIT_PROMOCAO').AsCurrency > 0);
          end
          else
          if ( pTipo = taICMS ) then
          begin
            pDataSet.FieldByName('PRODUTO').AsString := FieldByName('cod').AsString;
            
            dbProdutoDesconto.ReadOnly      := (pDataSet.FieldByName('PUNIT_PROMOCAO').AsCurrency > 0);
            dbProdutoTotalDesconto.ReadOnly := (pDataSet.FieldByName('PUNIT_PROMOCAO').AsCurrency > 0);
          end;

        end
        else
        begin
          if ( pTipo = taISS ) then
            ShowWarning('Código do serviço não cadastrado!')
          else
          if ( pTipo = taICMS ) then
            ShowWarning('Código do produto não cadastrado!');

          if ( pTipo = taISS ) then
          begin

            pDataSet.FieldByName('servico').Clear;

            if ( dbServico.Visible and dbServico.Enabled ) then
              dbServico.SetFocus;

          end
          else
          if ( pTipo = taICMS ) then
          begin

            pDataSet.FieldByName('produto').Clear;
            
            if ( dbProduto.Visible and dbProduto.Enabled ) then
              dbProduto.SetFocus;
              
          end;
        end;
    end;
  end;
end;

procedure TViewOS.dbServicoButtonClick(Sender: TObject);
var
  iCodigo : Integer;
  sCodigoAlfa,
  sNome   ,
  sUnidade,
  sNCM_SH ,
  sCST    : String;
  iUnidade,
  iCNAE   : Integer;
  cAliquota      ,
  cAliquotaPIS   ,
  cAliquotaCOFINS,
  cValorVenda    ,
  cValorPromocao : Currency;
begin
  cValorPromocao := 0;

  if ( dtsOSServicos.DataSet.State in [dsEdit, dsInsert] ) then
    if ( SelecionarServicoParaEntrada(Self,
      iCodigo, sCodigoAlfa, sNome, sUnidade, sNCM_SH, sCST, iUnidade, iCNAE,
      cAliquota, cAliquotaPIS, cAliquotaCOFINS, cValorVenda, cValorPromocao) ) then
    begin
      CampoServico('SERVICO').AsString := sCodigoAlfa;
      CarregarDadosServicoProduto( dtsOSServicos.DataSet, sCodigoAlfa, taISS );
    end;
end;


procedure TViewOS.RegistrarNovaRotinaSistema;
begin
  if ( Trim(RotinaID) <> EmptyStr ) then
  begin
    if BtnServicoInserir.Visible then
      SetRotinaSistema(ROTINA_TIPO_FUNCAO, RotinaInserirServicosID, 'Inserção/Ediçao de Serviços', RotinaID);

    if BtnProdutoInserir.Visible then
      SetRotinaSistema(ROTINA_TIPO_FUNCAO, RotinaInserirProdutosID, 'Inserção/Ediçao de Produtos', RotinaID);

    if BtnTecnicoInserir.Visible then
      SetRotinaSistema(ROTINA_TIPO_FUNCAO, RotinaInserirTecnicosID, 'Inserção/Ediçao de Técnicos', RotinaID);

    if BtnEventoInserir.Visible then
      SetRotinaSistema(ROTINA_TIPO_FUNCAO, RotinaInserirEventosID, 'Inserção/Ediçao de Eventos', RotinaID);

    if mnFinalizarEdicao.Visible then
      SetRotinaSistema(ROTINA_TIPO_FUNCAO, RotinaFinalizarEdicaoID, mnFinalizarEdicao.Caption, RotinaID);

    if mnIniciarAvaliacao.Visible then
      SetRotinaSistema(ROTINA_TIPO_FUNCAO, RotinaIniciarAvaliacaoID, mnIniciarAvaliacao.Caption, RotinaID);

    if mnLancarParecer.Visible then
      SetRotinaSistema(ROTINA_TIPO_FUNCAO, RotinaLancarParecerID, mnLancarParecer.Caption, RotinaID);

    if mnAprovarOS.Visible then
      SetRotinaSistema(ROTINA_TIPO_FUNCAO, RotinaAprovarOrdemServicoID, mnAprovarOS.Caption, RotinaID);

    if mnLancarAtendimento.Visible then
      SetRotinaSistema(ROTINA_TIPO_FUNCAO, RotinaLancarAtendimentoID, mnLancarAtendimento.Caption, RotinaID);

    if mnFinalizarOS.Visible then
      SetRotinaSistema(ROTINA_TIPO_FUNCAO, RotinaFinalizarOrdemServicoID, mnFinalizarOS.Caption, RotinaID);

    if mnFaturarOS.Visible then
      SetRotinaSistema(ROTINA_TIPO_FUNCAO, RotinaFaturarOrdemServicoID, mnFaturarOS.Caption, RotinaID);

    if btnRegerarTitulo.Visible then
      SetRotinaSistema(ROTINA_TIPO_FUNCAO, RotinaGerarImprimirBoletoID, 'Gerar/Imprimir Boletos', RotinaID);
  end;
end;

procedure TViewOS.FormShow(Sender: TObject);
begin
  inherited;
  RegistrarNovaRotinaSistema;
end;

function TViewOS.GetRotinaInserirServicosID: String;
begin
  Result := GetRotinaInternaID(BtnServicoInserir);
end;

function TViewOS.GetRotinaInserirProdutosID: String;
begin
  Result := GetRotinaInternaID(BtnProdutoInserir);
end;

function TViewOS.GetRotinaInserirTecnicosID: String;
begin
  Result := GetRotinaInternaID(BtnTecnicoInserir);
end;

function TViewOS.GetRotinaInserirEventosID: String;
begin
  Result := GetRotinaInternaID(BtnEventoInserir);
end;

procedure TViewOS.BtnProdutoInserirClick(Sender: TObject);
var
  iSequencial : Integer;
begin
  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  if ( dtsOSProdutos.DataSet.Active ) then
  begin
    GerarSequencial(dtsOSProdutos.DataSet, 'SEQ', iSequencial);

    dtsOSProdutos.DataSet.Append;
    CampoProduto('SEQ').Value := iSequencial;

    if ( dbProduto.Visible and dbProduto.Enabled ) then
      dbProduto.SetFocus;
  end;
end;

procedure TViewOS.BtnProdutoEditarClick(Sender: TObject);
begin
  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  if ( dtsOSProdutos.DataSet.RecordCount > 0 ) then
  begin
    dtsOSProdutos.DataSet.Edit;

    if ( dbProduto.Visible and dbProduto.Enabled ) then
      dbProduto.SetFocus;
  end;
end;

procedure TViewOS.BtnProdutoExcluirClick(Sender: TObject);

  procedure GetToTais(var pTotalBruto, pDescontos, pTotalLiquido, pTotalOS : Currency);
  var
    Item : Integer;
  begin
    // Varrer Produtos
    Item          := CampoProduto('SEQ').AsInteger;
    pTotalBruto   := 0.0;
    pDescontos    := 0.0;
    pTotalLiquido := 0.0;
    pTotalOS      := 0.0;

    dtsOSProdutos.DataSet.First;

    while not dtsOSProdutos.DataSet.Eof do
    begin
      pTotalBruto   := pTotalBruto   + CampoProduto('TOTAL_BRUTO').AsCurrency;
      pDescontos    := pDescontos    + CampoProduto('TOTAL_DESCONTO').AsCurrency;
      pTotalLiquido := pTotalLiquido + CampoProduto('TOTAL_LIQUIDO').AsCurrency;

      if (CampoProduto('APROVADO').AsInteger = 1) then
        pTotalOS := pTotalOS + CampoProduto('TOTAL_LIQUIDO').AsCurrency;

      dtsOSProdutos.DataSet.Next;
    end;

    dtsOSProdutos.DataSet.Locate('SEQ', Item, []);

    // Varrer Serviços
    Item := CampoServico('SEQ').AsInteger;

    dtsOSServicos.DataSet.First;

    while not dtsOSServicos.DataSet.Eof do
    begin
      pTotalOS := pTotalOS + CampoServico('TOTAL_LIQUIDO').AsCurrency;

      dtsOSServicos.DataSet.Next;
    end;

    dtsOSServicos.DataSet.Locate('SEQ', Item, []);
  end;

var
  cDescontos   ,
  cTotalBruto  ,
  cTotalLiquido,
  cTotalOS     : Currency;
begin
  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  if ( dtsOSProdutos.DataSet.RecordCount > 0 ) then
    if ( ShowConfirm('Deseja excluir o ítem selecionado?') ) then
    begin
      dtsOSProdutos.DataSet.Delete;

      GetToTais(cTotalBruto, cDescontos, cTotalLiquido, cTotalOS);

      if not (DtSrcTabela.DataSet.State in [dsEdit, dsInsert]) then
        DtSrcTabela.DataSet.Edit;

      CampoOS('TOTAL_PRODUTO').AsCurrency            := cTotalBruto;
      CampoOS('TOTAL_DESCONTOS_PRODUTOS').AsCurrency := cDescontos;

      // O valor total de custo da OS é atualizado via trigger
      CampoOS('TOTAL_BRUTO').AsCurrency     := CampoOS('TOTAL_SERVICO').AsCurrency + CampoOS('TOTAL_PRODUTO').AsCurrency;
      CampoOS('TOTAL_DESCONTOS').AsCurrency := CampoOS('TOTAL_DESCONTOS_SERVICOS').AsCurrency + CampoOS('TOTAL_DESCONTOS_PRODUTOS').AsCurrency;
      CampoOS('TOTAL_LIQUIDO').AsCurrency   := CampoOS('TOTAL_BRUTO').AsCurrency - CampoOS('TOTAL_DESCONTOS').AsCurrency;
      CampoOS('TOTAL_OS').AsCurrency        := cTotalOS;

      if ( CampoOS('TOTAL_PRODUTO').AsCurrency < 0 ) then
        CampoOS('TOTAL_PRODUTO').AsCurrency := 0;

      if ( CampoOS('TOTAL_DESCONTOS_PRODUTOS').AsCurrency < 0 ) then
        CampoOS('TOTAL_DESCONTOS_PRODUTOS').AsCurrency := 0;

      if ( CampoOS('TOTAL_OS').AsCurrency < 0 ) then
        CampoOS('TOTAL_OS').AsCurrency := 0;

      if ( CampoOS('TOTAL_BRUTO').AsCurrency < 0 ) then
        CampoOS('TOTAL_BRUTO').AsCurrency := 0;

      if ( CampoOS('TOTAL_DESCONTOS').AsCurrency < 0 ) then
        CampoOS('TOTAL_DESCONTOS').AsCurrency := 0;

      if ( CampoOS('TOTAL_LIQUIDO').AsCurrency < 0 ) then
        CampoOS('TOTAL_LIQUIDO').AsCurrency := 0;
    end;
end;

procedure TViewOS.BtnProdutoSalvarClick(Sender: TObject);

  procedure GetTotais(var pTotalBruto, pDescontos, pTotalLiquido, pTotalOS : Currency);
  var
    Item : Integer;
  begin
    // Varrer Produtos
    Item          := CampoProduto('SEQ').AsInteger;
    pTotalBruto   := 0.0;
    pDescontos    := 0.0;
    pTotalLiquido := 0.0;
    pTotalOS      := 0.0;

    dtsOSProdutos.DataSet.DisableControls;
    dtsOSProdutos.DataSet.First;

    while not dtsOSProdutos.DataSet.Eof do
    begin
      pTotalBruto   := pTotalBruto   + CampoProduto('TOTAL_BRUTO').AsCurrency;
      pDescontos    := pDescontos    + CampoProduto('TOTAL_DESCONTO').AsCurrency;
      pTotalLiquido := pTotalLiquido + CampoProduto('TOTAL_LIQUIDO').AsCurrency;

      if (CampoProduto('APROVADO').AsInteger = 1) then
        pTotalOS := pTotalOS + CampoProduto('TOTAL_LIQUIDO').AsCurrency;

      dtsOSProdutos.DataSet.Next;
    end;

    dtsOSProdutos.DataSet.Locate('SEQ', Item, []);
    dtsOSProdutos.DataSet.EnableControls;

    // Varrer Serviços
    Item := CampoServico('SEQ').AsInteger;

    dtsOSServicos.DataSet.DisableControls;
    dtsOSServicos.DataSet.First;

    while not dtsOSServicos.DataSet.Eof do
    begin
      pTotalOS := pTotalOS + CampoServico('TOTAL_LIQUIDO').AsCurrency;

      dtsOSServicos.DataSet.Next;
    end;

    dtsOSServicos.DataSet.Locate('SEQ', Item, []);
    dtsOSServicos.DataSet.EnableControls;
  end;

var
  cDescontos   ,
  cTotalBruto  ,
  cTotalLiquido,
  cTotalOS     : Currency;
begin
  if ( dtsOSProdutos.DataSet.State in [dsEdit, dsInsert] ) then
  begin

    if ( CampoProduto('PRODUTO').AsInteger = 0 ) then
    begin
      ShowWarning('Favor informar/selecionar o Produto.');
      dbProduto.SetFocus;
    end
    else
    if ( CampoProduto('QTDE').AsCurrency <= 0 ) then
    begin
      ShowWarning('Favor informar a Quantidade.');
      dbProdutoQuantidade.SetFocus;
    end
    else
    if ( CampoProduto('PUNIT').AsCurrency < 0 ) then
    begin
      ShowWarning('Favor informar o Valor Unitário.');
      dbProdutoValorUnit.SetFocus;
    end
    else
//    if ( (CampoProduto('DESCONTO').AsCurrency < 0) or (CampoProduto('DESCONTO').AsCurrency > 100) ) then
//    begin
//      ShowWarning('Percentual de desconto inválido.');
//      dbProdutoDesconto.SetFocus;
//    end
//    else
    if ( (CampoProduto('DESCONTO').AsCurrency > GetLimiteDescontoUser) and (CampoProduto('PUNIT_PROMOCAO').AsCurrency = 0) ) then
    begin
      ShowWarning('Limite de Desconto = ' + FormatFloat('0.00', GetLimiteDescontoUser) + '%');
      dbProdutoDesconto.SetFocus;
    end
    else
    begin
      if ( CampoProduto('DESCONTO').AsCurrency < 0 ) then
      begin
        CampoProduto('DESCONTO').AsCurrency       := 0.0;
        CampoProduto('DESCONTO_VALOR').AsCurrency := 0.0;
      end;

      dtsOSProdutos.DataSet.Post;

      GetTotais(cTotalBruto, cDescontos, cTotalLiquido, cTotalOS);

      if not (DtSrcTabela.DataSet.State in [dsEdit, dsInsert]) then
        DtSrcTabela.DataSet.Edit;

      CampoOS('TOTAL_PRODUTO').AsCurrency            := cTotalBruto;
      CampoOS('TOTAL_DESCONTOS_PRODUTOS').AsCurrency := cDescontos;

      // O valor total de custo da OS é atualizado via trigger
      CampoOS('TOTAL_BRUTO').AsCurrency     := CampoOS('TOTAL_SERVICO').AsCurrency + CampoOS('TOTAL_PRODUTO').AsCurrency;
      CampoOS('TOTAL_DESCONTOS').AsCurrency := CampoOS('TOTAL_DESCONTOS_SERVICOS').AsCurrency + CampoOS('TOTAL_DESCONTOS_PRODUTOS').AsCurrency;
      CampoOS('TOTAL_LIQUIDO').AsCurrency   := CampoOS('TOTAL_BRUTO').AsCurrency - CampoOS('TOTAL_DESCONTOS').AsCurrency;
      CampoOS('TOTAL_OS').AsCurrency        := cTotalOS;

      if ( CampoOS('TOTAL_PRODUTO').AsCurrency < 0 ) then
        CampoOS('TOTAL_PRODUTO').AsCurrency := 0;

      if ( CampoOS('TOTAL_DESCONTOS_PRODUTOS').AsCurrency < 0 ) then
        CampoOS('TOTAL_DESCONTOS_PRODUTOS').AsCurrency := 0;

      if ( CampoOS('TOTAL_OS').AsCurrency < 0 ) then
        CampoOS('TOTAL_OS').AsCurrency := 0;

      if ( CampoOS('TOTAL_BRUTO').AsCurrency < 0 ) then
        CampoOS('TOTAL_BRUTO').AsCurrency := 0;

      if ( CampoOS('TOTAL_DESCONTOS').AsCurrency < 0 ) then
        CampoOS('TOTAL_DESCONTOS').AsCurrency := 0;

      if ( CampoOS('TOTAL_LIQUIDO').AsCurrency < 0 ) then
        CampoOS('TOTAL_LIQUIDO').AsCurrency := 0;

      if BtnProdutoInserir.Visible and BtnProdutoInserir.Enabled then
        BtnProdutoInserir.SetFocus;
    end;
  end;
end;

procedure TViewOS.BtnTecnicoInserirClick(Sender: TObject);
begin
  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  if ( dtsOSTecnicos.DataSet.Active ) then
  begin
    dtsOSTecnicos.DataSet.Append;
    CampoTecnico('TECNICO').Clear;

    if ( dbTecnico.Visible and dbTecnico.Enabled ) then
      dbTecnico.SetFocus;
  end;
end;

procedure TViewOS.BtnTecnicoEditarClick(Sender: TObject);
begin
  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  if ( dtsOSTecnicos.DataSet.RecordCount > 0 ) then
  begin
    dtsOSTecnicos.DataSet.Edit;

    if ( dbTecnico.Visible and dbTecnico.Enabled ) then
      dbTecnico.SetFocus;
  end;
end;

procedure TViewOS.BtnTecnicoExcluirClick(Sender: TObject);
begin
  if ( dtsOSTecnicos.DataSet.RecordCount > 0 ) then
    if ( ShowConfirm('Deseja excluir o registro de técnico selecionado?') ) then
      dtsOSTecnicos.DataSet.Delete;
end;

procedure TViewOS.BtnTecnicoSalvarClick(Sender: TObject);
begin
  if ( dtsOSTecnicos.DataSet.State in [dsEdit, dsInsert] ) then
  begin

    if ( CampoTecnico('TECNICO').AsInteger = 0 ) then
    begin
      ShowWarning('Favor informar/selecionar o técnico.');
      dbTecnico.SetFocus;
    end
    else
    begin
      if ( CampoTecnico('COMISSAO_TIPO_LANC').AsInteger = 0 ) then // Por Percentual (%)
        CampoTecnico('COMISSAO_VALOR').AsCurrency      := 0.0
      else
      if ( CampoTecnico('COMISSAO_TIPO_LANC').AsInteger = 1 ) then // Por Valor (R$)
        CampoTecnico('COMISSAO_PERCENTUAL').AsCurrency := 0.0;

      if ( CampoTecnico('COMISSAO_PERCENTUAL').AsCurrency < 0 ) then
        CampoTecnico('COMISSAO_PERCENTUAL').AsCurrency := 0.0;
        
      if ( CampoTecnico('COMISSAO_VALOR').AsCurrency < 0 ) then
        CampoTecnico('COMISSAO_VALOR').AsCurrency := 0.0;

      CampoTecnico('NOME').AsString := dbTecnico.Text;  
      dtsOSTecnicos.DataSet.Post;

      if not (DtSrcTabela.DataSet.State in [dsEdit, dsInsert]) then
        GravarAlteracoes(Controller.Tecnicos);

      if BtnTecnicoInserir.Visible and BtnTecnicoInserir.Enabled then
        BtnTecnicoInserir.SetFocus;
    end;
  end;
end;

procedure TViewOS.btnTituloEditarClick(Sender: TObject);
begin
//  if ( not (CampoOS('STATUS').AsInteger in [STATUS_OS_FIN, STATUS_OS_FAT]) ) then
//    ShowWarning('É permitida a edição de títulos apenas para ordens de serviços finalizadas ou faturadas')
  if ( not (CampoOS('STATUS').AsInteger in [STATUS_OS_FAT]) ) then
    ShowWarning('É permitida a edição de títulos apenas para ordens de serviços faturadas')
  else
  if ( dtsTitulos.DataSet.IsEmpty ) then
    ShowWarning('Não existe(m) título(s) gerado(s) para esta venda')
  else
  if ( CampoOS('PAGTO_PRAZO').AsInteger = FLAG_SIM ) then
  begin
    if ( TitulosConfirmados(Self, CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger, CampoOS('DATA_FATURA').AsDateTime, GetTotalValorFormaPagto_APrazo) ) then
      AbrirTabelaTitulos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  end;
end;

procedure TViewOS.dtsOSTecnicosDataChange(Sender: TObject; Field: TField);
begin
  if ( dtsOSTecnicos.DataSet.State in [dsEdit, dsInsert] ) then
    if ( Field = CampoTecnico('COMISSAO_TIPO_LANC') ) then
    begin
      dbTecnicoPercentualComissao.ReadOnly := (CampoTecnico('COMISSAO_TIPO_LANC').AsInteger = 1); // Quando a comissão for por Valor (R$)
      dbTecnicoValorComissao.ReadOnly      := (CampoTecnico('COMISSAO_TIPO_LANC').AsInteger = 0); // Quando a comissão for por Percentual (%)
    end;
end;

procedure TViewOS.BtnTecnicoAtualizarComissaoClick(Sender: TObject);
begin
  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  if ( ShowConfirm('Deseja recalcular os valores (R$) de comissão de acordo com os percentuais informados?') ) then
    CalcularValorComissao;
end;

procedure TViewOS.CalcularValorComissao;
var
  cValorServico : Currency;
begin
  dtsOSTecnicos.DataSet.DisableControls;
  try
    cValorServico := GetTotalValorServicos;

    if ( dtsOSTecnicos.DataSet.Active ) then
    begin
      dtsOSTecnicos.DataSet.First;
      while not dtsOSTecnicos.DataSet.Eof do
      begin
        if ( CampoTecnico('COMISSAO_TIPO_LANC').AsInteger = 0 ) then // Comissão por Percentual (%)
        begin
          dtsOSTecnicos.DataSet.Edit;
          CampoTecnico('COMISSAO_VALOR').AsCurrency := cValorServico * CampoTecnico('COMISSAO_PERCENTUAL').AsCurrency / 100.0;
          dtsOSTecnicos.DataSet.Post;
        end;

        dtsOSTecnicos.DataSet.Next;
      end;

      if (CampoOS('STATUS').AsInteger >= STATUS_OS_APR) and (CampoOS('STATUS').AsInteger <= STATUS_OS_FAT) then
        GravarAlteracoes(Controller.Tecnicos);
    end;
  finally
    if ( dtsOSTecnicos.DataSet.Active ) then
      dtsOSTecnicos.DataSet.First;
      
    dtsOSTecnicos.DataSet.EnableControls;
  end;
end;

procedure TViewOS.mnFinalizarEdicaoClick(Sender: TObject);
begin
  if not mnFinalizarEdicao.Enabled then
    Exit;
    
  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  if ( ShowConfirm('Deseja finalizar a edição da Ordem de Serviço (OS)?') ) then
  begin
    DtSrcTabela.DataSet.Edit;

    CampoOS('STATUS').Value  := STATUS_OS_ABR;
    CampoOS('USUARIO').Value := gUsuarioLogado.Login;

    DtSrcTabela.DataSet.Post;
    GravarAlteracoes(FController);

    CommitTransaction;

    GravarEventoAutomatico('Finalização da Edição', 
      Format('* Edição da Ordem de Serviço finalizada por %s em %s às %s.', [
        gUsuarioLogado.Login, FormatDateTime('dd/mm/yyyy', GetDateDB), FormatDateTime('hh"h"mm', GetTimeDB)]), False);

    HabilitarDesabilitar_Btns;
  end;
end;

function TViewOS.GetRotinaFinalizarEdicaoID: String;
begin
  Result := GetRotinaInternaID(mnFinalizarEdicao);
end;

procedure TViewOS.dbgEventosKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  // Impede a exclusão de um registro em um DBGRID através das teclas CTRL+DEL
  if (Shift = [ssCtrl]) and (Key = SYS_KEY_DEL) Then
    Key := 0;
end;

procedure TViewOS.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if ( Sender = dbgEventos ) then
    if (Shift = [ssCtrl]) and (Key = SYS_KEY_DEL) Then
      Key := 0;

  if (pgcGuias.ActivePage = tbsTabela) then
    if (Shift = [ssCtrl]) and (Key = SYS_KEY_L) Then
      pnlLegendas.Visible := True;

  // Inserir

  if (Shift = [ssCtrl]) and (Key = VK_INSERT) Then
    Case pgcServicoFinalizar.ActivePageIndex of
      0 : dbgFormaPagtoKeyDown(Sender, Key, Shift);
      1 : dbgTitulosKeyDown(Sender, Key, Shift);
    end
  else

  // Editar

  if (Shift = [ssCtrl]) and (Key = VK_RETURN) Then
    Case pgcServicoFinalizar.ActivePageIndex of
      0 : dbgFormaPagtoKeyDown(Sender, Key, Shift);
      1 : dbgTitulosKeyDown(Sender, Key, Shift);
    end
  else

  // Excluir Tudo e reiniciar forma de pagamento

  if (Shift = [ssCtrl]) and (Key = VK_DELETE) Then
    Case pgcServicoFinalizar.ActivePageIndex of
      0: dbgFormaPagtoKeyDown(Sender, Key, Shift);
      1: dbgTitulosKeyDown(Sender, Key, Shift);
    end
  else
  if ( Key = VK_F6 ) then
    btnConsultarServico.Click
  else
  // Desistir na inserção de um novo equipamento, produto/serviço e ou técnico
  if ( (Key = VK_ESCAPE) and (pgcGuias.ActivePage = tbsCadastro) ) then
  begin
    Case pgcServicoDetalhe.ActivePageIndex of
      0 : // Equipamento(s)
        begin
          if ( (dtsOSEquipamentos.DataSet.State in [dsEdit, dsInsert]) and (Trim(dbEquimanetoDescricao.Text) = EmptyStr) ) then
            dtsOSEquipamentos.DataSet.Cancel
          else
            inherited;
        end;

      1 : // Serviço(s) a realizar
        begin
          Case pgcServicoProduto.ActivePageIndex of
            0 : // Serviços
              if ( (dtsOSServicos.DataSet.State in [dsEdit, dsInsert]) and (Trim(dbServico.Text) = EmptyStr) ) then
                dtsOSServicos.DataSet.Cancel
              else
                inherited;
            1 : // Produtos
              if ( (dtsOSProdutos.DataSet.State in [dsEdit, dsInsert]) and (Trim(dbProduto.Text) = EmptyStr) ) then
                dtsOSProdutos.DataSet.Cancel
              else
                inherited;
            2 : // Técnicos
              if ( (dtsOSTecnicos.DataSet.State in [dsEdit, dsInsert]) and (Trim(dbTecnico.Text) = EmptyStr) ) then
                dtsOSTecnicos.DataSet.Cancel
              else
                inherited;
            else
              inherited;
          end;
        end;

      else
        inherited;
    end;
  end
  else
    inherited;
end;

procedure TViewOS.BtnEventoInserirClick(Sender: TObject);
var
  iSequencial : Integer;
begin
  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  if ( dtsOSEventos.DataSet.Active ) then
  begin
    GerarSequencial(dtsOSEventos.DataSet, 'SEQUENCIAL', iSequencial);

    dtsOSEventos.DataSet.Append;
    CampoEvento('SEQUENCIAL').Value := iSequencial;

    if ( dbEventoData.Visible and dbEventoData.Enabled ) then
      dbEventoData.SetFocus;
  end;
end;

procedure TViewOS.BtnEventoEditarClick(Sender: TObject);
begin
  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  if ( dtsOSEventos.DataSet.RecordCount > 0 ) then
  begin
    if ( Copy(CampoEvento('EVENTO').AsString, 1, 1) = '*' ) then
    begin
      ShowWarning('Este evento não poderá ser alterado!');
      Abort;
    end;

    dtsOSEventos.DataSet.Edit;

    if ( dbEventoData.Visible and dbEventoData.Enabled ) then
      dbEventoData.SetFocus;
  end;
end;

procedure TViewOS.BtnEventoCancelarClick(Sender: TObject);
begin
  if ( dtsOSEventos.DataSet.State in [dsEdit, dsInsert] ) then
  begin
    dtsOSEventos.DataSet.Cancel;

    if ( BtnEventoInserir.Visible and BtnEventoInserir.Enabled ) then
      BtnEventoInserir.SetFocus;
  end;
end;

procedure TViewOS.BtnEventoSalvarClick(Sender: TObject);
begin
  if ( dtsOSEventos.DataSet.State in [dsEdit, dsInsert] ) then
  begin

    if ( CampoEvento('TECNICO').AsInteger = 0 ) then
    begin
      ShowWarning('Favor informar/selecionar o técnico.');
      dbEventoTecnico.SetFocus;
    end
    else
    if ( Trim(CampoEvento('DESCRICAO').AsString) = EmptyStr ) then
    begin
      ShowWarning('Favor informar a descrição do evento.');
      dbEventoDescricao.SetFocus;
    end
    else
    begin
      CampoEvento('TECNICO_NOME').AsString := dbEventoTecnico.Text;
      dtsOSEventos.DataSet.Post;

      if not (DtSrcTabela.DataSet.State in [dsEdit, dsInsert]) then
      begin
        GravarAlteracoes(Controller.Eventos);
        CommitTransaction;
      end;

      if ( BtnEventoInserir.Visible and BtnEventoInserir.Enabled ) then
        BtnEventoInserir.SetFocus;
    end;
  end;
end;

procedure TViewOS.GravarEventoAutomatico(pTitulo, pEvento: String; const pImprimir : Boolean);
var
  iSequencial : Integer;
begin
  if not dtsOSEventos.DataSet.Active then
    AbrirTabelaEventos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );

  GerarSequencial(dtsOSEventos.DataSet, 'SEQUENCIAL', iSequencial);

  dtsOSEventos.DataSet.Append;
  CampoEvento('SEQUENCIAL').Value   := iSequencial;
  CampoEvento('DESCRICAO').AsString := 'Evento Automático - ' + Trim(pTitulo);
  CampoEvento('EVENTO').AsString    := Trim(pEvento);
  CampoEvento('IMPRIMIR').AsInteger := IfThen(pImprimir, 1, 0);
  CampoEvento('TECNICO').Clear;
  dtsOSEventos.DataSet.Post;

  if not (DtSrcTabela.DataSet.State in [dsEdit, dsInsert]) then
  begin
    GravarAlteracoes(Controller.Eventos);
    CommitTransaction;
  end;
end;

procedure TViewOS.mnIniciarAvaliacaoClick(Sender: TObject);
begin
  if not mnIniciarAvaliacao.Enabled then
    Exit;
    
  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  if ( ShowConfirm('Deseja sinalizar que a Ordem de Serviço (OS) está em avaliação?') ) then
  begin
    DtSrcTabela.DataSet.Edit;

    CampoOS('STATUS').Value := STATUS_OS_AVL;

    DtSrcTabela.DataSet.Post;
    GravarAlteracoes(FController);

    CommitTransaction;

    GravarEventoAutomatico('Iniciada Avaliação',
      Format('* Sinalização de início de avaliação lançada por %s em %s às %s.', [
        gUsuarioLogado.Login, FormatDateTime('dd/mm/yyyy', GetDateDB), FormatDateTime('hh"h"mm', GetTimeDB)]), False);

    HabilitarDesabilitar_Btns;
  end;
end;

procedure TViewOS.dbgDadosDrawColumnCell(Sender: TObject;
  const Rect: TRect; DataCol: Integer; Column: TColumn;
  State: TGridDrawState);
begin
  inherited;
  if (Sender = dbgDados) then
  begin
    // Desenhar retângulo na primeira célula da linha

    if (Column.Index = 0) then
      dbgDados.Canvas.Rectangle(Rect.Left - 20, Rect.Top, Rect.Left - 1, Rect.Top + 18);

    with dbgDados.DataSource.DataSet do
    begin
      // Destacar atrazos
      
      if ( (FieldByName('DATA_PREVISAO_CONCLUSAO').AsDateTime < fDataAtual) and (FieldByName('STATUS').AsInteger > STATUS_OS_EDT) and (FieldByName('STATUS').AsInteger < STATUS_OS_FIN) ) then
        dbgDados.Canvas.Brush.Color := lblOSAtrasada.Color;

      // Destacar status
      
      Case FieldByName('STATUS').AsInteger of
        STATUS_OS_EDT :
          begin
            if (Column.Index = 0) then
            begin
              dbgDados.Canvas.Font.Color  := shpOSEmEdicao.Brush.Color;
              dbgDados.Canvas.Brush.Color := shpOSEmEdicao.Brush.Color;
              dbgDados.Canvas.Brush.Style := shpOSEmEdicao.Brush.Style;
            end;
          end;

        STATUS_OS_ABR :
          begin
            dbgDados.Canvas.Font.Color := lblOSAberta.Font.Color;
            if (Column.Index = 0) then
            begin
              dbgDados.Canvas.Font.Color  := shpOSAberta.Brush.Color;
              dbgDados.Canvas.Brush.Color := shpOSAberta.Brush.Color;
              dbgDados.Canvas.Brush.Style := shpOSAberta.Brush.Style;
            end;
          end;

        STATUS_OS_AVL :
          begin
            if (Column.Index = 0) then
            begin
              dbgDados.Canvas.Font.Color  := shpOSAvaliacao.Brush.Color;
              dbgDados.Canvas.Brush.Color := shpOSAvaliacao.Brush.Color;
              dbgDados.Canvas.Brush.Style := shpOSAvaliacao.Brush.Style;
            end;
          end;

        STATUS_OS_PAR :
          begin
            if (Column.Index = 0) then
            begin
              dbgDados.Canvas.Font.Color  := shpOSParecer.Brush.Color;
              dbgDados.Canvas.Brush.Color := shpOSParecer.Brush.Color;
              dbgDados.Canvas.Brush.Style := shpOSParecer.Brush.Style;
            end;
          end;

        STATUS_OS_APR :
          begin
            if (Column.Index = 0) then
            begin
              dbgDados.Canvas.Font.Color  := shpOSAprovada.Brush.Color;
              dbgDados.Canvas.Brush.Color := shpOSAprovada.Brush.Color;
              dbgDados.Canvas.Brush.Style := shpOSAprovada.Brush.Style;
            end;
          end;

        STATUS_OS_ATE :
          begin
            if (Column.Index = 0) then
            begin
              dbgDados.Canvas.Font.Color  := shpOSAtendimento.Brush.Color;
              dbgDados.Canvas.Brush.Color := shpOSAtendimento.Brush.Color;
              dbgDados.Canvas.Brush.Style := shpOSAtendimento.Brush.Style;
            end;
          end;

        STATUS_OS_FIN :
          begin
            if (Column.Index = 0) then
            begin
              dbgDados.Canvas.Font.Color  := shpOSFinalizada.Brush.Color;
              dbgDados.Canvas.Brush.Color := shpOSFinalizada.Brush.Color;
              dbgDados.Canvas.Brush.Style := shpOSFinalizada.Brush.Style;
            end;
          end;

        STATUS_OS_FAT :
          begin
            if (Column.Index = 0) then
            begin
              dbgDados.Canvas.Font.Color  := shpOSFaturada.Brush.Color;
              dbgDados.Canvas.Brush.Color := shpOSFaturada.Brush.Color;
              dbgDados.Canvas.Brush.Style := shpOSFaturada.Brush.Style;
            end;
          end;

        STATUS_OS_NFS :
          begin
            if (Column.Index = 0) then
            begin
              dbgDados.Canvas.Font.Color  := shpOSNFSeEmitida.Brush.Color;
              dbgDados.Canvas.Brush.Color := shpOSNFSeEmitida.Brush.Color;
              dbgDados.Canvas.Brush.Style := shpOSNFSeEmitida.Brush.Style;
            end;
          end;

        STATUS_OS_CAN :
          begin
            dbgDados.Canvas.Font.Color := lblOSCancelada.Font.Color;
            if (Column.Index = 0) then
            begin
              dbgDados.Canvas.Brush.Color := shpOSCancelada.Brush.Color;
              dbgDados.Canvas.Brush.Style := shpOSCancelada.Brush.Style;
            end;
          end;
      end;
    end;

    dbgDados.DefaultDrawDataCell(Rect, dbgDados.Columns[DataCol].Field, State);
  end;

  if (Sender = dbgEventos) then
  begin
    with dbgEventos.DataSource.DataSet do
    begin
      if (FieldByName('IMPRIMIR').AsInteger = 0) then
        dbgEventos.Canvas.Font.Color := clRed;
    end;

    dbgEventos.DefaultDrawDataCell(Rect, dbgEventos.Columns[DataCol].Field, State);
  end;

  if (Sender = dbgServicos) then
    if (Column.Field = CampoServico('APROVADO')) then
    begin
      TDBGrid(Sender).Canvas.FillRect(Rect);
      ImgList.Draw(TDBGrid(Sender).Canvas, Rect.Left + 4, Rect.Top + 1, 43);
      if (Column.Field.AsInteger = 1) then
        ImgList.Draw(TDBGrid(Sender).Canvas, Rect.Left + 4, Rect.Top + 1, 14);
    end;

  if (Sender = dbgProdutos) then
    if (Column.Field = CampoProduto('APROVADO')) then
    begin
      TDBGrid(Sender).Canvas.FillRect(Rect);
      ImgList.Draw(TDBGrid(Sender).Canvas, Rect.Left + 4, Rect.Top + 1, 43);
      if (Column.Field.AsInteger = 1) then
        ImgList.Draw(TDBGrid(Sender).Canvas, Rect.Left + 4, Rect.Top + 1, 14);
    end;
end;

procedure TViewOS.mnLancarParecerClick(Sender: TObject);
var
  eEvento : TStringList;
begin
  if not mnLancarParecer.Enabled then
    Exit;

  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  eEvento := TStringList.Create;
  try
    if SetEvento(Self, eEvento) then
    begin
      DtSrcTabela.DataSet.Edit;

      CampoOS('STATUS').Value := STATUS_OS_PAR;

      DtSrcTabela.DataSet.Post;
      GravarAlteracoes(FController);

      CommitTransaction;

      GravarEventoAutomatico('Parecer/Diagnóstico',
        '*' + #13 + AnsiUpperCase(Trim(eEvento.Text)) +
        #13#13 + Format('Registrado por %s em %s às %s.', [
          gUsuarioLogado.Login, FormatDateTime('dd/mm/yyyy', GetDateDB), FormatDateTime('hh"h"mm', GetTimeDB)]), True);

      HabilitarDesabilitar_Btns;
    end;
  finally
    eEvento.Free;
  end;
end;

procedure TViewOS.dbProdutoButtonClick(Sender: TObject);
var
  iCodigo : Integer;
  sCodigoAlfa,
  sNome      ,
  sUnidade,
  sNCM_SH ,
  sCST    : String;
  iUnidade,
  iCFOP   : Integer;
  cAliquota       ,
  cAliquotaPIS    ,
  cAliquotaCOFINS ,
  cValorVenda     ,
  cValorPromocao  ,
  cValorIPI       ,
  cPercentualRedBC,
  cValorCusto ,
  cEstoque    ,
  cReserva    : Currency;
begin
  cValorPromocao := 0;

  if ( dtsOSProdutos.DataSet.State in [dsEdit, dsInsert] ) then
    if ( SelecionarProdutoParaEntrada(Self, iCodigo, sCodigoAlfa, sNome, sUnidade, sNCM_SH, sCST, iUnidade, iCFOP,
      cAliquota, cAliquotaPIS, cAliquotaCOFINS, cValorVenda, cValorPromocao, cValorIPI, cPercentualRedBC, cValorCusto,
      cEstoque, cReserva    ) ) then
    begin
      CampoProduto('PRODUTO').AsString := sCodigoAlfa;
      CarregarDadosServicoProduto( dtsOSProdutos.DataSet, sCodigoAlfa, taICMS );
    end;
end;

procedure TViewOS.mnAprovarOSClick(Sender: TObject);
begin
(*

  Observações:
    1 - Ao gravar a OS com o novo status de "Aprovada", a trigger responsável por totalizar o Valor de Aprovação
        será disparada.

*)
  if not mnAprovarOS.Enabled then
    Exit;

  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  RecarregarRegistro;
  if not (CampoOS('STATUS').AsInteger in [STATUS_OS_ABR, STATUS_OS_AVL, STATUS_OS_PAR]) then
  begin
    ShowWarning('Apenas Ordens de Serviços abertas, com avaliação ou com parecer técnico podem ser aprovadas.');
    Abort;
  end;

  // Verificar a forma e condição de pagamentos, quanto ao valor

  if (CampoOS('TOTAL_OS').AsCurrency <> GetTotalValorFormaPagto) then
  begin
    pgcServicoFinalizar.ActivePage := TbsRecebimento;
    ShowWarning('O Valor Líquido da OS está diferente do Total líquido na Forma/Condição de Pagamento.' + #13 + 'Favor corrigir Valores na Forma/Condição de Pagamento.');

    if ( dbgFormaPagto.Visible and dbgFormaPagto.Enabled ) then
      dbgFormaPagto.SetFocus;

    Abort;
  end;

  if ( CampoOS('TOTAL_SERVICO').AsCurrency > 0 ) then
    if not ServicosAprovados then
    begin
      ShowWarning('Nenhum serviço fora marcado como aprovado pelo cliente!');
      Abort;
    end;

  if (gSistema.Codigo = SISTEMA_GESTAO_COM) then
    if ( CampoOS('TOTAL_PRODUTO').AsCurrency > 0 ) then
      if not ProdutosAprovados then
      begin
        ShowWarning('Nenhum material/produto fora marcado como aprovado pelo cliente!');
        Abort;
      end;

  if ( ShowConfirm('Deseja marcar Ordem de Serviço (OS) como aprovada pelo cliente?') ) then
  begin
    DtSrcTabela.DataSet.Edit;

    CampoOS('STATUS').Value         := STATUS_OS_APR;
    CampoOS('DATA_APROVACAO').Value := GetDateDB;

    DtSrcTabela.DataSet.Post;
    GravarAlteracoes(FController);

    CommitTransaction;

    GravarEventoAutomatico('Aprovação do(s) Serviço(s)', 
      Format('* Ordem de Serviço marcada como sido aprovada pelo cliente, segundo o usuário %s, registrado em %s às %s.', [
        gUsuarioLogado.Login, FormatDateTime('dd/mm/yyyy', GetDateDB), FormatDateTime('hh"h"mm', GetTimeDB)]), False);

    RecarregarRegistro;
    HabilitarDesabilitar_Btns;
  end;
end;

procedure TViewOS.BtnServicoAprovarClick(Sender: TObject);
begin
  if not GetPermissaoRotinaInterna(mnAprovarOS, True) then
    Abort;

  if ( dtsOSServicos.DataSet.RecordCount > 0 ) then
  begin
    if (CampoServico('APROVADO').AsInteger = 1) then
      Exit;

    if (CampoServico('PUNIT').AsCurrency = 0) then
      ShowWarning('Serviço sem valor informado!')
    else
    begin
      dtsOSServicos.DataSet.Edit;
      CampoServico('APROVADO').AsInteger := 1;
      dtsOSServicos.DataSet.Post;

      if not (DtSrcTabela.DataSet.State in [dsEdit, dsInsert]) then
      begin
        GravarAlteracoes(Controller.Servicos);
        CommitTransaction;
      end;

      GravarEventoAutomatico('Aprovação de Orçamento (Serviço)',
        Format('* Serviço "%s" marcado como tido aprovação do cliente pelo usuário %s em %s às %s.', [
          CampoServico('DESCRI_APRESENTACAO').AsString,
          gUsuarioLogado.Login,
          FormatDateTime('dd/mm/yyyy', GetDateDB),
          FormatDateTime('hh"h"mm', GetTimeDB)]), False);
    end;
  end;
end;

procedure TViewOS.BtnProdutoAprovarClick(Sender: TObject);
begin
  if not GetPermissaoRotinaInterna(mnAprovarOS, True) then
    Abort;

  if ( dtsOSProdutos.DataSet.RecordCount > 0 ) then
  begin
    if (CampoProduto('APROVADO').AsInteger = 1) then
      Exit;

    if (CampoProduto('PUNIT').AsCurrency = 0) then
      ShowWarning('Material/Produto sem valor informado!')
    else
    begin
      dtsOSProdutos.DataSet.Edit;
      CampoProduto('APROVADO').AsInteger := 1;
      dtsOSProdutos.DataSet.Post;

      if not (DtSrcTabela.DataSet.State in [dsEdit, dsInsert]) then
      begin
        GravarAlteracoes(Controller.Produtos);
        CommitTransaction;
      end;

      GravarEventoAutomatico('Aprovação de Orçamento (Produto)',
        Format('* Material/produto "%s" marcado como tido aprovação do cliente pelo usuário %s em %s às %s.', [
          CampoProduto('DESCRI_APRESENTACAO').AsString,
          gUsuarioLogado.Login,
          FormatDateTime('dd/mm/yyyy', GetDateDB),
          FormatDateTime('hh"h"mm', GetTimeDB)]), False);
    end;
  end;
end;

procedure TViewOS.dbgDadosTitleClick(Column: TColumn);
begin
  if (Column.Index = 0) then
    pnlLegendas.Visible := True;
end;

procedure TViewOS.btnFecharLegendaClick(Sender: TObject);
begin
  pnlLegendas.Visible := False;
end;

function TViewOS.ServicosAprovados: Boolean;
var
  bRetorno : Boolean;
begin
  bRetorno := False;
  try
    if not dtsOSServicos.DataSet.Active then
      Exit;

    dtsOSServicos.DataSet.DisableControls;
    dtsOSServicos.DataSet.First;
    while not dtsOSServicos.DataSet.Eof do
    begin
      bRetorno := (CampoServico('APROVADO').AsInteger = 1);
      if bRetorno then
        Break;
        
      dtsOSServicos.DataSet.Next;
    end;
  finally
    dtsOSServicos.DataSet.First;
    dtsOSServicos.DataSet.EnableControls;

    Result := bRetorno;
  end;
end;

function TViewOS.ProdutosAprovados: Boolean;
var
  bRetorno : Boolean;
begin
  bRetorno := False;
  try
    if not dtsOSProdutos.DataSet.Active then
      Exit;

    dtsOSProdutos.DataSet.DisableControls;
    dtsOSProdutos.DataSet.First;
    while not dtsOSProdutos.DataSet.Eof do
    begin
      bRetorno := (CampoProduto('APROVADO').AsInteger = 1);
      if bRetorno then
        Break;

      dtsOSProdutos.DataSet.Next;
    end;
  finally
    dtsOSProdutos.DataSet.First;
    dtsOSProdutos.DataSet.EnableControls;

    Result := bRetorno;
  end;
end;

procedure TViewOS.mnLancarAtendimentoClick(Sender: TObject);
var
  eEvento : TStringList;
begin
  if not mnLancarAtendimento.Enabled then
    Exit;

  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

//  if ( ShowConfirm('Deseja marcar Ordem de Serviço (OS) como estando atendimento?') ) then
//  begin
//    DtSrcTabela.DataSet.Edit;
//
//    CampoOS('STATUS').Value := STATUS_OS_ATE;
//
//    DtSrcTabela.DataSet.Post;
//    GravarAlteracoes(FController);
//
//    CommitTransaction;
//
//    GravarEventoAutomatico('Atendimento da OS',
//      Format('* Sinalização de início de atendimento lançada por %s em %s às %s.', [
//        gUsuarioLogado.Login, FormatDateTime('dd/mm/yyyy', GetDateDB), FormatDateTime('hh"h"mm', GetTimeDB)]), False);
//
//    HabilitarDesabilitar_Btns;
//  end;

  eEvento := TStringList.Create;
  try
    if SetEvento(Self, eEvento) then
    begin
      DtSrcTabela.DataSet.Edit;

      CampoOS('STATUS').Value := STATUS_OS_ATE;

      DtSrcTabela.DataSet.Post;
      GravarAlteracoes(FController);

      CommitTransaction;

      GravarEventoAutomatico('Atendimento da OS',
        IfThen(Trim(eEvento.Text) = EmptyStr, EmptyStr, AnsiUpperCase(Trim(eEvento.Text)) + #13#13) +
        Format('* Sinalização de início/andamento de atendimento lançada por %s em %s às %s.', [
          gUsuarioLogado.Login, FormatDateTime('dd/mm/yyyy', GetDateDB), FormatDateTime('hh"h"mm', GetTimeDB)]), False);

      HabilitarDesabilitar_Btns;
    end;
  finally
    eEvento.Free;
  end;
end;

procedure TViewOS.mnFinalizarOSClick(Sender: TObject);
begin
  if not mnFinalizarOS.Enabled then
    Exit;

  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  RecarregarRegistro;

  if not (CampoOS('STATUS').AsInteger in [STATUS_OS_APR, STATUS_OS_ATE]) then
  begin
    ShowWarning('Apenas Ordens de Serviços aprovadas ou em atendimento podem ser finalizadas.');
    Abort;
  end;

  if ( ShowConfirm('Deseja marcar Ordem de Serviço (OS) como finalizada?') ) then
  begin
    DtSrcTabela.DataSet.Edit;

    CampoOS('STATUS').Value           := STATUS_OS_FIN;
    CampoOS('DATA_FINALIZACAO').Value := GetDateDB;

    DtSrcTabela.DataSet.Post;
    GravarAlteracoes(FController);

    CalcularValorComissao;

    CommitTransaction;

    GravarEventoAutomatico('Finalização da OS',
      Format('* Sinalização de finalização lançada por %s em %s às %s.', [
        gUsuarioLogado.Login, FormatDateTime('dd/mm/yyyy', GetDateDB), FormatDateTime('hh"h"mm', GetTimeDB)]), False);

    HabilitarDesabilitar_Btns;
  end;
end;

procedure TViewOS.btnRegerarTituloClick(Sender: TObject);
begin
//  if ( not (CampoOS('STATUS').AsInteger in [STATUS_OS_FIN, STATUS_OS_FAT]) ) then
//    ShowWarning('É permitida a geração de títulos apenas para Ordem de Serviços finalizadas ou faturadas')
  if ( not (CampoOS('STATUS').AsInteger in [STATUS_OS_FAT]) ) then
    ShowWarning('É permitida a geração de títulos apenas para Ordem de Serviços faturadas')
  else
  if ( not dtsTitulos.DataSet.IsEmpty ) then
    ShowWarning('Já existe(m) título(s) gerado(s) para esta venda')
  else
  if ( ShowConfirm('Confirma geração do(s) título(s) a receber da venda?') ) then
  begin
    GerarTitulos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
    AbrirTabelaTitulos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  end;
end;

procedure TViewOS.GerarTitulos(const aAno: Smallint;
  const aControle: Integer);
begin
  try

    try

      with fdStpGerarTitulos do
      begin
        ParamByName('ano_os').AsInteger := aAno;
        ParamByName('num_os').AsInteger := aControle;
        ExecProc;
        CommitTransaction;
      end;

    except
      On E : Exception do
      begin
        //DMBusiness.ibtrnsctnBusiness.Rollback;
        ShowError('Erro ao tentar gerar títulos de recebimento.' + #13#13 + E.Message);
      end;
    end;

  finally
  end;
end;

procedure TViewOS.btnGerarBoletoClick(Sender: TObject);
begin
  if ( not FormaPagtoEmitiBoleto(0) ) then
  begin
    ShowWarning('Forma(s) de Pagamento(s) não permite a emissão de boletos!');
    Exit;
  end;

  if not GetPermissaoRotinaInterna(nmGerarImprimirBoletos, True) then
    Abort;

  if ( not dtsTitulos.DataSet.IsEmpty ) then
  begin
    GerarBoleto(Self, dbCliente.Text,
      CampoOS('CLIENTE').AsInteger,
      CampoOS('ANO').AsInteger,
      CampoOS('CONTROLE').AsInteger,
      toBoletoOS);
    AbrirTabelaTitulos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  end;
end;

procedure TViewOS.mnpCorrigirEnderecoEntregaClick(Sender: TObject);
var
  sDadosEntrega : TStringList;
begin
  if not (CampoOS('STATUS').AsInteger in [STATUS_OS_FIN, STATUS_OS_FAT]) then
    Exit;

  sDadosEntrega := TStringList.Create;
  try
    if Trim(CampoOS('DADOS_ENTREGA').AsString) <> EmptyStr then
      sDadosEntrega.Text := CampoOS('DADOS_ENTREGA').AsString
    else
      sDadosEntrega.Text :=
        '* Responsável pelo(s) serviço(s)..: ' + #13 +
        '* Endereço de entrega/realização..: ' + #13 + GetClienteEndereco(CampoOS('CLIENTE').AsInteger, True);

    if SetDadosEntrega(Self, sDadosEntrega) then
    begin
      Controller.AtualizarDadosEntrega(sDadosEntrega.Text);

      RecarregarRegistro;
      pgcServicoFinalizar.ActivePage := TbsLocalRealizacao;
    end;
  finally
    sDadosEntrega.Free;
  end;
end;

procedure TViewOS.nmGerarImprimirBoletosClick(Sender: TObject);
var
  bExisteTitulo,
  bProsseguir  : Boolean;
  sDestinatario,
  sMensagem    ,
  sDocumento   ,
  sFileNamePDF : String;
const
  MSG_REF_NFE = 'Referente a NFS-e %s';
  MSG_REF_DOC = 'Referente a Ordem de Serviço No. %s';
begin
  if DtSrcTabela.DataSet.IsEmpty then
    Exit;

  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  if (DtSrcTabela.DataSet.State in [dsEdit, dsInsert]) then
    Exit;

  // Montar identificação do documento para título de e-mail

  if ( CampoOS('NFS_NUMERO').AsLargeInt > 0 ) then
  begin
    sMensagem  := Format(MSG_REF_NFE, [FormatFloat('###0000000', CampoOS('NFS_NUMERO').AsLargeInt)]);
    sDocumento := 'NFSe ' + FormatFloat('###0000000', CampoOS('NFS_NUMERO').AsLargeInt) + '-' + CampoOS('NFS_SERIE').AsString;
  end
  else
  begin
    sMensagem  := Format(MSG_REF_DOC, [CampoOS('ANO').AsString + '/' + FormatFloat('##00000', CampoOS('CONTROLE').AsInteger)]);
    sDocumento := 'OS. ' + CampoOS('ANO').AsString + '/' + FormatFloat('##00000', CampoOS('CONTROLE').AsInteger);
  end;

  sDestinatario := GetClienteEmail(CampoOS('CLIENTE').AsInteger);

  DMNFe.ConfigurarEmail(CampoOS('EMPRESA').AsString, sDestinatario, 'Boleta Bancária - ' + sDocumento, sMensagem);

  AbrirTabelaTitulos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  bExisteTitulo := not dtsTitulos.DataSet.IsEmpty;

  if BoletosGerados then
  begin
    ReImprimirBoleto(Self, dbCliente.Text, CampoOS('CLIENTE').AsInteger,
      CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger, CampoTitulo('CODBANCO').AsInteger, toBoletoOS, sFileNamePDF);
    Exit;
  end;

  try
    if (not BoletosGerados) and bExisteTitulo then
    begin
      bProsseguir := FormaPagtoEmitiBoleto(0);
      if not bProsseguir then
        ShowWarning('Forma(s) de Pagamento(s) não permite a emissão de boletos!');

      if bProsseguir then
        bProsseguir := dtsOSFormaPagto.DataSet.Locate('PAGTO_PRAZO', FLAG_SIM, []);

      if bProsseguir then
        bProsseguir := ShowConfirm('Deseja gerar boletos para os títulos da Ordem de Serviço?');

      if bProsseguir then
      begin
        btnGerarBoleto.Click;
        Exit;
      end
      else
        Exit;
    end;

    if (not BoletosGerados) then
      ShowWarning('Não existem títulos com boletos gerados para a Ordem de Serviço.')
    else
      ReImprimirBoleto(Self, dbCliente.Text, CampoOS('CLIENTE').AsInteger,
        CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger, CampoTitulo('CODBANCO').AsInteger, toBoletoOS, sFileNamePDF);
  finally
    dtsTitulos.DataSet.Filter   := EmptyStr;
    dtsTitulos.DataSet.Filtered := False;
  end;
end;

procedure TViewOS.nmImprimirOrcamentoClick(Sender: TObject);
begin
  if ( DtSrcTabela.DataSet.IsEmpty ) then
    Exit;

  with DMNFe, DMNFSe do
  begin

    if ( CampoOS('STATUS').AsInteger = STATUS_OS_CAN ) then
    begin
      ShowWarning('Ordem de Serviço cancelada não pode ser impressa!');
      Exit;
    end;

    CarregarDadosEmpresa(CampoOS('EMPRESA').AsString, 'Orçamento');
    AbrirEmitente( CampoOS('EMPRESA').AsString );
    AbrirTomador( CampoOS('CLIENTE').AsInteger );
    AbrirOS( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger, False );

    if GetEmitirCupom then
      if ( ShowConfirm('Deseja imprimir em formato CUPOM?', 'Impressão', MB_DEFBUTTON1) ) then
      begin
//        if DMNFe.IsEstacaoEmiteNFCe and ((CampoOS('NFE').AsCurrency > 0) and (CampoOS('MODELO_NF').AsInteger = 1)) then // Modelo 1 (NFC-e [65])
//        begin
//          if DMNFe.TipoEmissaoCupomTexto(DtSrcTabela.DataSet.FieldByName('CODEMP').AsString) then
//            DMNFe.ImprimirCupomNaoFiscal(
//                DtSrcTabela.DataSet.FieldByName('CODEMP').AsString
//              , DtSrcTabela.DataSet.FieldByName('CODCLIENTE').AsInteger
//              , FormatDateTime('dd/mm/yy hh:mm', GetDateTimeDB)
//              , DtSrcTabela.DataSet.FieldByName('ANO').AsInteger
//              , DtSrcTabela.DataSet.FieldByName('CODCONTROL').AsInteger)
//          else
//            DMNFe.ImprimirDANFE_ESCPOSACBr(
//                DtSrcTabela.DataSet.FieldByName('CODEMP').AsString
//              , DtSrcTabela.DataSet.FieldByName('CODCLIENTE').AsInteger
//              , DtSrcTabela.DataSet.FieldByName('ANO').AsInteger
//              , DtSrcTabela.DataSet.FieldByName('CODCONTROL').AsInteger);
//        end
//        else
        if GetCupomNaoFiscalEmitir and (CampoOS('STATUS').AsInteger in [STATUS_OS_FAT, STATUS_OS_NFS]) then
          ImprimirCupomNaoFiscalOS(
              CampoOS('EMPRESA').AsString
            , CampoOS('CLIENTE').AsInteger
            , FormatDateTime('dd/mm/yy hh:mm', GetDateTimeDB)
            , CampoOS('ANO').AsInteger
            , CampoOS('CONTROLE').AsInteger)
        else
        if ( GetModeloEmissaoCupom = MODELO_CUPOM_ORCAMENTO ) then
        begin
          ImprimirCupomOrcamentoOS(
              CampoOS('EMPRESA').AsString
            , CampoOS('CLIENTE').AsInteger
            , FormatDateTime('dd/mm/yy hh:mm', GetDateTimeDB)
            , CampoOS('ANO').AsInteger
            , CampoOS('CONTROLE').AsInteger)
        end
        else
        if ( GetModeloEmissaoCupom = MODELO_CUPOM_POOLER ) then
        begin
          frrECFPoolerOS.PrepareReport;
          frrECFPoolerOS.Print;
        end;

        Exit;
      end;

    frrOSOrcamento.ShowReport;

  end;
end;

procedure TViewOS.nmImprimirOSClick(Sender: TObject);
begin
  if ( DtSrcTabela.DataSet.IsEmpty ) then
    Exit;

  with DMNFe, DMNFSe do
  begin
    if ( CampoOS('STATUS').AsInteger = STATUS_OS_CAN ) then
    begin
      ShowWarning('Ordem de Serviço cancelada não pode ser impressa!');
      Exit;
    end;

    CarregarDadosEmpresa(CampoOS('EMPRESA').AsString, 'Ordem de Serviço');
    AbrirEmitente( CampoOS('EMPRESA').AsString );
    AbrirTomador( CampoOS('CLIENTE').AsInteger );
    AbrirOS( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger, False );

    frrOS.ShowReport;
  end;
end;

procedure TViewOS.mnFaturarOSClick(Sender: TObject);
var
  cValorAPagar : Currency;
  iCxAno   ,
  iCxNumero,
  iCxContaCorrente : Integer;
  aDataFatura : TDateTime;
  aObservacao : TStringList;
begin
  if not mnFaturarOS.Enabled then
    Exit;

  if not GetPermissaoRotinaInterna(Sender, True) then
    Abort;

  iCxAno    := 0;
  iCxNumero := 0;
  iCxContaCorrente := 0;

  RecarregarRegistro;

  aDataFatura := GetDateDB;
  aObservacao := TStringList.Create;
  aObservacao.Add('Ordem de Serviço: ' + CampoOS('ANO').AsString + '/' + FormatFloat('###00000', CampoOS('CONTROLE').AsInteger));

  AbrirTabelaFormasPagto ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  AbrirTabelaServicos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
  AbrirTabelaProdutos    ( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );

  if not (CampoOS('STATUS').AsInteger = STATUS_OS_FIN) then
  begin
    ShowWarning('Apenas Ordens de Serviços finalizadas podem ser faturadas.');
    Abort;
  end;

  // Verificar se cliente está bloqueado, caso algum pagamento da OS seja a prazo

  if dtsOSFormaPagto.DataSet.Locate('PAGTO_PRAZO', FLAG_SIM, []) then
    if ( CampoOS('BLOQUEADO').AsInteger = 1 ) then
    begin
      ShowWarning('Cliente bloqueado!' + #13#13 + 'Motivo:' + #13 + CampoOS('BLOQUEADO_MOTIVO').AsString);
      Exit;
    end;

  // Verificar se existe caixa aberto para o usuário do sistema

  dtsOSFormaPagto.DataSet.DisableControls;
  dtsOSFormaPagto.DataSet.First;
  while not dtsOSFormaPagto.DataSet.Eof do
  begin
    aObservacao.Add('- ' + CampoFormaPagto('FormaPagtoDescricao').AsString + ' ' + CampoFormaPagto('CondicaoPagtoDescricao').AsString);
    aObservacao.Add('- R$ ' + FormatFloat(',0.00', CampoFormaPagto('VALOR_FPAGTO').AsCurrency));
    if ( CampoFormaPagto('PAGTO_PRAZO').AsInteger = FLAG_NAO ) then
      if ( not CaixaAberto(CampoOS('EMPRESA').AsString, gUsuarioLogado.Login, GetDateDB, CampoFormaPagto('FORMAPAGTO').AsInteger, iCxAno, iCxNumero, iCxContaCorrente) ) then
      begin
        ShowWarning('Não existe caixa aberto para o usuário na forma de pagamento ' + QuotedStr(CampoFormaPagto('FormaPagtoDescricao').AsString) + '.');
        Break;
      end;

    dtsOSFormaPagto.DataSet.Next;
  end;
  dtsOSFormaPagto.DataSet.EnableControls;
  dtsOSFormaPagto.DataSet.First;

  cValorAPagar := GetTotalValorServicos;

//  if ( dtsOSTecnicos.DataSet.RecordCount = 0 ) then
//    if ShowConfirmation('Comissão', 'Não existem registros para pagamento de comissão nesta Ordem de Serviço.' + #13#13 + 'Deseja continuar o processo de faturamento?') then
//      Exit;
//
  if ( dtsOSTecnicos.DataSet.RecordCount > 0 ) then
    CalcularValorComissao;

  DtSrcTabela.DataSet.Edit;

  // Verificar dados da(s) Forma(s) de Pagamento(s)

  if ( dtsOSFormaPagto.DataSet.RecordCount = 0 ) then
  begin
    ShowWarning('Favor informar a forma e/ou condição de pagamento');
    pgcServicoFinalizar.ActivePage := TbsRecebimento;
    dbgFormaPagto.SetFocus;
  end
  else
  if ( GetTotalValorFormaPagto <= 0 ) then
  begin
    ShowWarning('Favor informar corretamente o valor de cada forma/condição de pagamento');
    pgcServicoFinalizar.ActivePage := TbsRecebimento;
    dbgFormaPagto.SetFocus;
  end
  else
  if ( GetTotalValorFormaPagto > cValorAPagar ) then
  begin
    ShowWarning('O Total A Pagar informado na forma/condição de pagamento é MAIOR que o Valor Total da Ordem de Serviço.' + #13#13 + 'Favor corrigir os valores.');
    pgcServicoFinalizar.ActivePage := TbsRecebimento;
    dbgFormaPagto.SetFocus;
  end
  else
  if ( GetTotalValorFormaPagto < cValorAPagar ) then
  begin
    ShowWarning('O Total A Pagar informado na forma/condição de pagamento é MENOR que o Valor Total da Ordem de Serviço.' + #13#13 + 'Favor corrigir os valores.');
    pgcServicoFinalizar.ActivePage := TbsRecebimento;
    dbgFormaPagto.SetFocus;
  end
  else
  //if ( ShowConfirm('Confirma o faturamento da Ordem de Serviço selecionada?') ) then
  if SetMemoFaturaData(Self, aDataFatura, aObservacao, 'Observações') then
  begin
    if dtsOSFormaPagto.DataSet.Locate('PAGTO_PRAZO', FLAG_SIM, []) then
    begin
      GetTitulosAbertos( CampoOS('CLIENTE').AsInteger );
      if ( (fdQryTotalTitulosAbertosVALOR_LIMITE.AsCurrency > 0.0) and (GetTotalValorFormaPagto_APrazo > fdQryTotalTitulosAbertosVALOR_LIMITE_DISPONIVEL.AsCurrency) ) then
      begin
        ShowWarning('O Valor Total A Prazo está acima do Valor Limite disponível para o cliente.' + #13#13 + 'Favor comunicar ao setor financeiro.');
        Exit;
      end;
    end;

    DtSrcTabela.DataSet.Edit;

    CampoOS('STATUS').Value         := STATUS_OS_FAT;
    CampoOS('DATA_FATURA').Value    := aDataFatura;
    CampoOS('OBSERVACOES').AsString := IfThen(Trim(CampoOS('OBSERVACOES').AsString) = EmptyStr
      , aObservacao.Text
      , CampoOS('OBSERVACOES').AsString + #13#13 + aObservacao.Text);

    DtSrcTabela.DataSet.Post;
    GravarAlteracoes(FController);

    GravarEventoAutomatico('Faturamento da OS',
      Format('* Faturamento da Ordem de Serviço lançada por %s em %s às %s.', [
        gUsuarioLogado.Login, FormatDateTime('dd/mm/yyyy', GetDateDB), FormatDateTime('hh"h"mm', GetTimeDB)]), False);

    CommitTransaction;

    GerarTitulos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );
    AbrirTabelaTitulos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );

    ShowInformation('Ordem de Serviço faturada com sucesso !' + #13#13 + 'Ano/Controle: ' + CampoOS('ANO').AsString + '/' + FormatFloat('##0000000', CampoOS('CONTROLE').AsInteger));

    // Confirmar vencimentos de cada parcela

    if dtsOSFormaPagto.DataSet.Locate('PAGTO_PRAZO', FLAG_SIM, []) then
      if ( TitulosConfirmados(Self, CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger, CampoOS('DATA_FATURA').AsDateTime, GetTotalValorFormaPagto_APrazo) ) then
        AbrirTabelaTitulos( CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger );

    HabilitarDesabilitar_Btns;

    // Formas de Pagamento que nao sejam a prazo

    dtsOSFormaPagto.DataSet.First;
    while not dtsOSFormaPagto.DataSet.Eof do
    begin
      if ( CampoFormaPagto('PAGTO_PRAZO').AsInteger = FLAG_NAO ) then
        if ( dtsTitulos.DataSet.Locate('FORMA_PAGTO', CampoFormaPagto('FORMAPAGTO').AsInteger, []) ) then
          RegistrarPagamento(CampoTitulo('ANOLANC').AsInteger, CampoTitulo('NUMLANC').AsInteger,
            GetDateDB,
            CampoFormaPagto('FORMAPAGTO').AsInteger,
            CampoFormaPagto('VALOR_FPAGTO').AsCurrency,
            toRecebimentoOS,
            CampoOS('ANO').AsInteger,
            CampoOS('CONTROLE').AsInteger);

      dtsOSFormaPagto.DataSet.Next;
    end;

    // Registrar o Número do Caixa na Venda Finalizada

    RegistrarCaixaNaOS(
        CampoOS('ANO').AsInteger
      , CampoOS('CONTROLE').AsInteger
      , iCxAno
      , iCxNumero);

    if ( iCxContaCorrente > 0 ) then
      GerarSaldoContaCorrente(iCxContaCorrente, GetDateDB);

    RdgStatusOS.ItemIndex := 0;

    // Imprimir Cupom

    if GetEmitirCupom then
    begin
      if GetEmitirCupomAutomatico then
        if GetCupomNaoFiscalEmitir then
          DMNFSe.ImprimirCupomNaoFiscalOS(CampoOS('EMPRESA').AsString
            , CampoOS('CLIENTE').AsInteger
            , FormatDateTime('dd/mm/yy hh:mm', GetDateTimeDB)
            , CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger);
    end
    else
      ShowInformation('Faturamento', 'Ordem de Serviço faturada com sucesso.');
  end
  else
  begin
    if (DtSrcTabela.DataSet.State = dsEdit) then
      DtSrcTabela.DataSet.Cancel;
  end;

(*

  DtSrcTabela.DataSet.Edit;

  if ( CampoOS('VENDEDOR_COD').AsInteger = 0 ) then
  begin
    ShowWarning('Favor informar o vendedor');
    dbVendedor.SetFocus;
  end
  else
  if ( QuantidadeInvalida ) then
  begin
    ShowWarning('Quantidade informada para o ítem ' + FormatFloat('#00', cdsTabelaItensSEQ.AsInteger) + ' está acima da quantidade disponível no estoque.');
    if ( btnProdutoEditar.Visible and btnProdutoEditar.Enabled ) then
      btnProdutoEditar.SetFocus;
  end
  else

  // Verificar dados da(s) Forma(s) de Pagamento(s)

  if ( cdsVendaFormaPagto.RecordCount = 0 ) then
  begin
    ShowWarning('Favor informar a forma e/ou condição de pagamento');
    pgcMaisDados.ActivePage := tbsRecebimento;
    dbgFormaPagto.SetFocus;
  end
  else
  if ( GetTotalValorFormaPagto <= 0 ) then
  begin
    ShowWarning('Favor informar corretamente o valor de cada forma/condição de pagamento');
    pgcMaisDados.ActivePage := tbsRecebimento;
    dbgFormaPagto.SetFocus;
  end
  else
  if ( GetTotalValorFormaPagto > CampoOS('TOTALVENDA').AsCurrency ) then
  begin
    ShowWarning('O Total A Pagar informado na forma/condição de pagamento é MAIOR que o Valor Total da Venda.' + #13#13 + 'Favor corrigir os valores.');
    pgcMaisDados.ActivePage := tbsRecebimento;
    dbgFormaPagto.SetFocus;
  end
  else
  if ( GetTotalValorFormaPagto < CampoOS('TOTALVENDA').AsCurrency ) then
  begin
    ShowWarning('O Total A Pagar informado na forma/condição de pagamento é MENOR que o Valor Total da Venda.' + #13#13 + 'Favor corrigir os valores.');
    pgcMaisDados.ActivePage := tbsRecebimento;
    dbgFormaPagto.SetFocus;
  end
  else
  if ( ShowConfirm('Confirma a finalização da venda selecionada?') ) then
  begin
    if ( CampoOS('VENDA_PRAZO').AsInteger = 1 ) then
    begin
      GetComprasAbertas( CampoOS('CODCLIENTE').AsInteger );
      if ( GetTotalValorFormaPagto_APrazo > qryTotalComprasAbertasVALOR_LIMITE_DISPONIVEL.AsCurrency ) then
      begin
        ShowWarning('O Valor Total A Prazo da venda está acima do Valor Limite disponível para o cliente.' + #13#13 + 'Favor comunicar ao setor financeiro.');
        Exit;
      end;
    end;

    if GetGerarEstoqueCliente then
      iGerarEstoqueCliente := 1
    else
      iGerarEstoqueCliente := 0;

    DtSrcTabela.DataSet.Edit;

    CampoOS('STATUS').Value                := STATUS_VND_FIN;
    CampoOS('DTVENDA').Value               := GetDateTimeDB;
    CampoOS('DTFINALIZACAO_VENDA').Value   := GetDateTimeDB;
    CampoOS('GERAR_ESTOQUE_CLIENTE').Value := iGerarEstoqueCliente;

    DtSrcTabela.DataSet.Post;
    GravarAlteracoes(FController);

    CommitTransaction;

    GerarTitulos( CampoOS('ANO').AsInteger, CampoOS('CODCONTROL').AsInteger );
    AbrirTabelaTitulos( CampoOS('ANO').AsInteger, CampoOS('CODCONTROL').AsInteger );

    ShowInformation('Venda finalizada com sucesso !' + #13#13 + 'Ano/Controle: ' + CampoOS('ANO').AsString + '/' + FormatFloat('##0000000', CampoOS('CODCONTROL').AsInteger));

    // Confirmar vencimentos de cada parcela

    if ( CampoOS('VENDA_PRAZO').AsInteger = 1 ) then
      if ( TitulosConfirmados(Self, CampoOS('ANO').AsInteger, CampoOS('CODCONTROL').AsInteger, GetTotalValorFormaPagto_APrazo) ) then
        AbrirTabelaTitulos( CampoOS('ANO').AsInteger, CampoOS('CODCONTROL').AsInteger );

    HabilitarDesabilitar_Btns;

    // Formas de Pagamento que nao seja a prazo

    cdsVendaFormaPagto.First;
    while not cdsVendaFormaPagto.Eof do
    begin
      if ( cdsVendaFormaPagtoVENDA_PRAZO.AsInteger = 0 ) then
        if ( dtsTitulos.DataSet.Locate('FORMA_PAGTO', cdsVendaFormaPagtoFORMAPAGTO_COD.AsInteger, []) ) then
          RegistrarPagamento(CampoTitulo('ANOLANC').AsInteger, CampoTitulo('NUMLANC').AsInteger, GetDateDB, cdsVendaFormaPagtoFORMAPAGTO_COD.AsInteger,
            cdsVendaFormaPagtoVALOR_FPAGTO.AsCurrency, CampoOS('ANO').AsInteger, CampoOS('CODCONTROL').AsInteger);

      cdsVendaFormaPagto.Next;
    end;

    // Registrar o Número do Caixa na Venda Finalizada

    RegistrarCaixaNaVenda(
        CampoOS('ANO').AsInteger
      , CampoOS('CODCONTROL').AsInteger
      , CxAno
      , CxNumero
      , (gSistema.Codigo = SISTEMA_PDV));

    if ( CxContaCorrente > 0 ) then
      GerarSaldoContaCorrente(CxContaCorrente, GetDateDB);

    RdgStatusVenda.ItemIndex := 0;

    // Imprimir Cupom

    if GetEmitirCupom then
      if GetEmitirCupomAutomatico then
        if GetCupomNaoFiscalEmitir then
          DMNFe.ImprimirCupomNaoFiscal(CampoOS('CODEMP').AsString
            , CampoOS('CODCLIENTE').AsInteger
            , FormatDateTime('dd/mm/yy hh:mm', GetDateTimeDB)
            , CampoOS('ANO').AsInteger, CampoOS('CODCONTROL').AsInteger)
        else
          ; // Emitir Cupom Fiscal
  end;

*)
    
end;

function TViewOS.GetTotalValorServicos: Currency;
var
  cValorServico : Currency;
begin
//  if ( CampoOS('TOTAL_APROVADO_SERVICO').AsCurrency > 0 ) then
//    cValorServico := CampoOS('TOTAL_APROVADO_SERVICO').AsCurrency
//  else
//    cValorServico := CampoOS('TOTAL_OS').AsCurrency;
  if (CampoOS('STATUS').AsInteger > STATUS_OS_FIN) then
    cValorServico := CampoOS('TOTAL_OS').AsCurrency
  else
  if ( (CampoOS('TOTAL_APROVADO_SERVICO').AsCurrency > 0) or (CampoOS('TOTAL_APROVADO_PRODUTO').AsCurrency > 0) ) then
    cValorServico :=
      CampoOS('TOTAL_APROVADO_SERVICO').AsCurrency +
      CampoOS('TOTAL_APROVADO_PRODUTO').AsCurrency
  else
    cValorServico := CampoOS('TOTAL_OS').AsCurrency;

  Result := cValorServico;
end;

procedure TViewOS.GetTitulosAbertos(pCliente: Integer);
begin
  with fdQryTotalTitulosAbertos do
  begin
    Close;
    ParamByName('cliente').AsInteger := pCliente;
    Open;
  end;
end;

procedure TViewOS.btbtnCancelarOSClick(Sender: TObject);
var
 iNumero : Integer;
begin
  if ( DtSrcTabela.DataSet.IsEmpty ) then
    Exit;

  RecarregarRegistro;

  if ( (CampoOS('NFS_LOTE').AsInteger > 0) and (CampoOS('NFS_NUMERO').AsInteger = 0) ) then
  begin
    ShowWarning('O processo de geração de NFS-e para esta Ordem de Serviço já foi solicitado, mas não fora concluído.' + #13 +
      'Desta forma não seré perdida o cancelamento da Ordem de Serviço.' + #13#13 + 'Favor consultar junto a SEFA Municipal e processar o Recibo de número ' +
        CampoOS('NFS_LOTE').AsString + ' e comunicar ao suporte.');
    Exit;
  end;

  if ( PossuiTitulosPagos(CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger) ) then
  begin
    ShowWarning('A Ordem de Serviço possui título(s) já baixado(s).' + #13 + 'Favor providenciar a exclusão da(s) baixa(s) para que esta possa ser cancelada!');
    Exit;
  end;

  if ( CancelarOS(Self, CampoOS('ANO').AsInteger, CampoOS('CONTROLE').AsInteger) ) then
    with DtSrcTabela.DataSet do
    begin
      GravarEventoAutomatico('Cancelamento da OS',
        Format('* Cancelamento da Ordem de Serviço lançada por %s em %s às %s.', [
          gUsuarioLogado.Login, FormatDateTime('dd/mm/yyyy', GetDateDB), FormatDateTime('hh"h"mm', GetTimeDB)]), False);

      iNumero := CampoOS('CONTROLE').AsInteger;

      FecharAbrirOS;

      DtSrcTabela.DataSet.Locate('CONTROLE', iNumero, []);

      ShowInformation('Ordem de Serviço cancelada com sucesso.' + #13#13 + 'Ano/Controle: ' + CampoOS('ANO').AsString + '/' + FormatFloat('##0000000', CampoOS('CONTROLE').AsInteger));

      HabilitarDesabilitar_Btns;
    end;
end;

function TViewOS.PossuiTitulosPagos(const aAno: Smallint;
  const aControle: Integer): Boolean;
var
  bReturn : Boolean;
begin
  try
    bReturn := Controller.PossuiTitulosPagos(aAno, aControle);
  except
    On E : Exception do
    begin
      bReturn := False;
      ShowError('Erro ao tentar consultar títulos baixados do cliente.' + #13#13 + E.Message);
    end;
  end;

  Result := bReturn;
end;

function TViewOS.GetRotinaAprovarOrdemServicoID: String;
begin
  Result := GetRotinaInternaID(mnAprovarOS);
end;

function TViewOS.GetRotinaFaturarOrdemServicoID: String;
begin
  Result := GetRotinaInternaID(mnFaturarOS);
end;

function TViewOS.GetRotinaGerarImprimirBoletoID : String;
begin
  Result := GetRotinaInternaID(btnRegerarTitulo);
end;

function TViewOS.GetRotinaFinalizarOrdemServicoID: String;
begin
  Result := GetRotinaInternaID(mnFinalizarOS);
end;

function TViewOS.GetRotinaLancarAtendimentoID: String;
begin
  Result := GetRotinaInternaID(mnLancarAtendimento);
end;

function TViewOS.GetRotinaIniciarAvaliacaoID: String;
begin
  Result := GetRotinaInternaID(mnIniciarAvaliacao);
end;

function TViewOS.GetRotinaLancarParecerID: String;
begin
  Result := GetRotinaInternaID(mnLancarParecer);
end;

function TViewOS.GetTotalValorFormaPagto_APrazo: Currency;
var
  cReturn : Currency;
begin
  cReturn := 0;

  with dtsOSFormaPagto.DataSet do
  begin
    DisableControls;

    if (State in [dsEdit, dsInsert]) then
      Post;

    First;
    while not Eof do
    begin
      if ( CampoFormaPagto('PAGTO_PRAZO').AsInteger = FLAG_SIM ) then
        cReturn := cReturn + CampoFormaPagto('VALOR_FPAGTO').AsCurrency;
      Next;
    end;
    First;

    EnableControls;
  end;
  Result := cReturn;
end;

function TViewOS.Controller: IControllerOS;
begin
  Result := (FController as IControllerOS);
end;

function TViewOS.CampoOS(const aFieldName: String): TField;
begin
  Result := DtSrcTabela.DataSet.FieldByName(aFieldName);
end;

function TViewOS.CampoEquipamento(const aFieldName: String): TField;
begin
  Result := dtsOSEquipamentos.DataSet.FieldByName(aFieldName);
end;

function TViewOS.CampoFormaPagto(const aFieldName: String): TField;
begin
  Result := dtsOSFormaPagto.DataSet.FieldByName(aFieldName);
end;

function TViewOS.CampoServico(const aFieldName: String): TField;
begin
  Result := dtsOSServicos.DataSet.FieldByName(aFieldName);
end;

function TViewOS.CampoProduto(const aFieldName: String): TField;
begin
  Result := dtsOSProdutos.DataSet.FieldByName(aFieldName);
end;

function TViewOS.CampoTecnico(const aFieldName: String): TField;
begin
  Result := dtsOSTecnicos.DataSet.FieldByName(aFieldName);
end;

function TViewOS.CampoTitulo(const aFieldName: String): TField;
begin
  Result := dtsTitulos.DataSet.FieldByName(aFieldName);
end;

function TViewOS.CampoEvento(const aFieldName: String): TField;
begin
  Result := dtsOSEventos.DataSet.FieldByName(aFieldName);
end;

procedure TViewOS.GravarAlteracoes(const aController: IControllerCustom);
begin
  // Equivalente ao antigo "TIBDataSet.ApplyUpdates" (FireDAC em CachedUpdates)
  aController.DAO.ApplyUpdates;
  aController.DAO.CommitUpdates;
end;

procedure TViewOS.FecharAbrirOS;
begin
  // Reabre a consulta da OS mantendo os filtros aplicados
  FController.DAO.Close;
  FController.DAO.Open;
  Tabela.Configurar;
end;

initialization
  FormFunction.RegisterForm('ViewOS', TViewOS);

end.
