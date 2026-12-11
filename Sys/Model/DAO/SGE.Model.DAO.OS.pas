unit SGE.Model.DAO.OS;

(*
  IMR - 11/12/2026 :
    Criação da unit (camada Model do Controle de OS - Ordens de Serviços), em
    substituição aos componentes IBX (TIBDataSet + TIBUpdateSQL) da antiga tela
    "UGeOS". Segue o mesmo padrão de "SGE.Model.DAO.Entrada": o SQL de cada
    tabela fica no DAO e os comandos de INSERT/UPDATE/DELETE são gerados pelo
    FireDAC a partir de "TableName" e "KeyFields".

    Tabelas:
    - TBOS
    - TBOS_EQUIPAMENTO
    - TBOS_FORMAPAGTO
    - TBOS_SERVICO
    - TBOS_PRODUTO
    - TBOS_TECNICO
    - TBOS_EVENTO
    - TBCONTREC (apenas consulta)

  IMR - 11/12/2026 :
    Colunas de join/expressão (ex.: LEGENDA) deixam de ser obrigatórias
    ("IgnorarCampoJoin"): a gravação de uma OS nova pedia "* LEGENDA".
*)

interface

uses
  System.SysUtils,
  Data.DB,
  SGE.Model.DAO,
  SGE.Model.DAO.Interfaces;

type
  // Ordem de Serviço (OS)
  TModelDAOOS = class(TModelDAO, IModelDAOCustom)
    private
      procedure SetProviderFlags;
      procedure StatusGetText(Sender: TField; var Text: string; DisplayText: Boolean);
      procedure DataSetAfterOpen(DataSet: TDataSet);
    protected
      constructor Create;
    public
      destructor Destroy; override;
      class function New : IModelDAOCustom;

      function CreateLookupComboBoxList : IModelDAOCustom; virtual; abstract;
  end;

  // Equipamentos do cliente na OS
  TModelDAOOSEquipamento = class(TModelDAO, IModelDAOCustom)
    private
      procedure SetProviderFlags;
      procedure EquipamentoGetText(Sender: TField; var Text: string; DisplayText: Boolean);
      procedure DevolvidoGetText(Sender: TField; var Text: string; DisplayText: Boolean);
      procedure DataSetAfterOpen(DataSet: TDataSet);
    protected
      constructor Create;
    public
      destructor Destroy; override;
      class function New : IModelDAOCustom;

      function CreateLookupComboBoxList : IModelDAOCustom; virtual; abstract;
  end;

  // Formas/Condições de Pagamento da OS
  TModelDAOOSFormaPagto = class(TModelDAO, IModelDAOCustom)
    private
      procedure SetProviderFlags;
      procedure DataSetAfterOpen(DataSet: TDataSet);
    protected
      constructor Create;
    public
      destructor Destroy; override;
      class function New : IModelDAOCustom;

      function CreateLookupComboBoxList : IModelDAOCustom; virtual; abstract;
  end;

  // Serviços da OS
  TModelDAOOSServico = class(TModelDAO, IModelDAOCustom)
    private
      procedure SetProviderFlags;
      procedure SequenciaGetText(Sender: TField; var Text: string; DisplayText: Boolean);
      procedure DataSetAfterOpen(DataSet: TDataSet);
    protected
      constructor Create;
    public
      destructor Destroy; override;
      class function New : IModelDAOCustom;

      function CreateLookupComboBoxList : IModelDAOCustom; virtual; abstract;
  end;

  // Produtos/Materiais da OS
  TModelDAOOSProduto = class(TModelDAO, IModelDAOCustom)
    private
      procedure SetProviderFlags;
      procedure SequenciaGetText(Sender: TField; var Text: string; DisplayText: Boolean);
      procedure DataSetAfterOpen(DataSet: TDataSet);
    protected
      constructor Create;
    public
      destructor Destroy; override;
      class function New : IModelDAOCustom;

      function CreateLookupComboBoxList : IModelDAOCustom; virtual; abstract;
  end;

  // Técnicos da OS (comissões)
  TModelDAOOSTecnico = class(TModelDAO, IModelDAOCustom)
    private
      procedure SetProviderFlags;
      procedure DataSetAfterOpen(DataSet: TDataSet);
    protected
      constructor Create;
    public
      destructor Destroy; override;
      class function New : IModelDAOCustom;

      function CreateLookupComboBoxList : IModelDAOCustom; virtual; abstract;
  end;

  // Títulos A Receber gerados pela OS (apenas consulta)
  TModelDAOOSTitulo = class(TModelDAO, IModelDAOCustom)
    protected
      constructor Create;
    public
      destructor Destroy; override;
      class function New : IModelDAOCustom;

      function CreateLookupComboBoxList : IModelDAOCustom; virtual; abstract;
  end;

  // Eventos (histórico) da OS
  TModelDAOOSEvento = class(TModelDAO, IModelDAOCustom)
    private
      procedure SetProviderFlags;
      procedure DataSetAfterOpen(DataSet: TDataSet);
    protected
      constructor Create;
    public
      destructor Destroy; override;
      class function New : IModelDAOCustom;

      function CreateLookupComboBoxList : IModelDAOCustom; virtual; abstract;
  end;

implementation

uses
  UDMBusiness; // Constantes STATUS_OS_*

procedure IgnorarCampoJoin(const aDataSet : TDataSet; const aFieldName : String);
begin
  // Campo de tabela relacionada (ou expressão): fora do Insert/Update e nunca
  // obrigatório. O FireDAC marca como "Required" a coluna derivada de campo
  // NOT NULL (ex.: "os.status as legenda"), o que barrava a gravação.
  IgnorarCampo(aDataSet, aFieldName);
  if Assigned(aDataSet.Fields.FindField(aFieldName)) then
    aDataSet.FieldByName(aFieldName).Required := False;
end;

{ TModelDAOOS }

constructor TModelDAOOS.Create;
begin
  inherited Create;
  FConn
    .Query
      .TableName('TBOS')
      .AliasTableName('os')
      .KeyFields('ano;controle')
      .SQL
        .Clear
        .Add('Select                ')
        .Add('    os.*              ')
        .Add('  , cl.nome           ')
        .Add('  , cl.nomefant       ')
        .Add('  , cl.cnpj           ')
        .Add('  , cl.pessoa_fisica  ')
        .Add('  , cl.bloqueado      ')
        .Add('  , cl.bloqueado_motivo')
        .Add('  , os.status as legenda')
        .Add('from TBOS os          ')
        .Add('  left join TBCLIENTE cl on (cl.codigo = os.cliente)')
      .&End
    .OpenEmpty
    .CloseEmpty;

  FConn.Query.DataSet.AfterOpen := DataSetAfterOpen;
end;

destructor TModelDAOOS.Destroy;
begin
  inherited;
end;

class function TModelDAOOS.New: IModelDAOCustom;
begin
  Result := Self.Create;
end;

procedure TModelDAOOS.SetProviderFlags;
begin
  IgnorarCampoJoin(FConn.Query.DataSet, 'nome');
  IgnorarCampoJoin(FConn.Query.DataSet, 'nomefant');
  IgnorarCampoJoin(FConn.Query.DataSet, 'cnpj');
  IgnorarCampoJoin(FConn.Query.DataSet, 'pessoa_fisica');
  IgnorarCampoJoin(FConn.Query.DataSet, 'bloqueado');
  IgnorarCampoJoin(FConn.Query.DataSet, 'bloqueado_motivo');
  IgnorarCampoJoin(FConn.Query.DataSet, 'legenda');
end;

procedure TModelDAOOS.StatusGetText(Sender: TField; var Text: string; DisplayText: Boolean);
begin
  if not Sender.IsNull then
    Case Sender.AsInteger of
      STATUS_OS_EDT : Text := 'Em edição';
      STATUS_OS_ABR : Text := 'Aberta';
      STATUS_OS_AVL : Text := 'Em avaliação';
      STATUS_OS_PAR : Text := 'Parecer';
      STATUS_OS_APR : Text := 'Aprovada';
      STATUS_OS_ATE : Text := 'Em atendimento';
      STATUS_OS_FIN : Text := 'Finalizada';
      STATUS_OS_FAT : Text := 'Faturada';
      STATUS_OS_NFS : Text := 'NF Emitida';
      STATUS_OS_CAN : Text := 'Cancelada';
    end;
end;

procedure TModelDAOOS.DataSetAfterOpen(DataSet: TDataSet);
begin
  SetProviderFlags;
  FConn.Query.DataSet.FieldByName('STATUS').OnGetText := StatusGetText;
end;

{ TModelDAOOSEquipamento }

constructor TModelDAOOSEquipamento.Create;
begin
  inherited Create;
  FConn
    .Query
      .TableName('TBOS_EQUIPAMENTO')
      .AliasTableName('ep')
      .KeyFields('ano;controle;equipamento')
      .SQL
        .Clear
        .Add('Select               ')
        .Add('    ep.ano           ')
        .Add('  , ep.controle      ')
        .Add('  , ep.equipamento   ')
        .Add('  , ep.usuario       ')
        .Add('  , ep.tecnico       ')
        .Add('  , ep.data_entrega  ')
        .Add('  , ep.hora_entrega  ')
        .Add('  , ep.estado_entrega')
        .Add('  , ep.observacao    ')
        .Add('  , ep.devolvido     ')
        .Add('  , e.descricao      ')
        .Add('  , e.marca          ')
        .Add('  , e.modelo         ')
        .Add('  , e.referencia     ')
        .Add('  , e.serial         ')
        .Add('  , t.descricao as tipo')
        .Add('from TBOS_EQUIPAMENTO ep')
        .Add('  left join TBCLIENTE_EQUIPAMENTO e on (e.codigo = ep.equipamento)')
        .Add('  left join SYS_TIPO_EQUIPAMENTO t on (t.codigo = e.tipo)')
      .&End
      .Where('ep.ano      = :ano')
      .Where('ep.controle = :controle')
      .ParamByName('ano', 0)
      .ParamByName('controle', 0)
    .Open;

  FConn.Query.DataSet.AfterOpen := DataSetAfterOpen;
end;

destructor TModelDAOOSEquipamento.Destroy;
begin
  inherited;
end;

class function TModelDAOOSEquipamento.New: IModelDAOCustom;
begin
  Result := Self.Create;
end;

procedure TModelDAOOSEquipamento.SetProviderFlags;
begin
  IgnorarCampoJoin(FConn.Query.DataSet, 'descricao');
  IgnorarCampoJoin(FConn.Query.DataSet, 'marca');
  IgnorarCampoJoin(FConn.Query.DataSet, 'modelo');
  IgnorarCampoJoin(FConn.Query.DataSet, 'referencia');
  IgnorarCampoJoin(FConn.Query.DataSet, 'serial');
  IgnorarCampoJoin(FConn.Query.DataSet, 'tipo');
end;

procedure TModelDAOOSEquipamento.EquipamentoGetText(Sender: TField; var Text: string; DisplayText: Boolean);
begin
  if not Sender.IsNull then
    Text := FormatFloat('00', Sender.DataSet.RecNo);
end;

procedure TModelDAOOSEquipamento.DevolvidoGetText(Sender: TField; var Text: string; DisplayText: Boolean);
begin
  if not Sender.IsNull then
    if Sender.AsInteger = 1 then
      Text := 'X'
    else
      Text := EmptyStr;
end;

procedure TModelDAOOSEquipamento.DataSetAfterOpen(DataSet: TDataSet);
begin
  SetProviderFlags;
  FConn.Query.DataSet.FieldByName('EQUIPAMENTO').OnGetText := EquipamentoGetText;
  FConn.Query.DataSet.FieldByName('DEVOLVIDO').OnGetText   := DevolvidoGetText;
end;

{ TModelDAOOSFormaPagto }

constructor TModelDAOOSFormaPagto.Create;
begin
  inherited Create;
  FConn
    .Query
      .TableName('TBOS_FORMAPAGTO')
      .AliasTableName('fp')
      .KeyFields('ano;controle;formapagto')
      .SQL
        .Clear
        .Add('Select              ')
        .Add('    fp.ano          ')
        .Add('  , fp.controle     ')
        .Add('  , fp.formapagto   ')
        .Add('  , fp.condicaopagto')
        .Add('  , fp.pagto_prazo  ')
        .Add('  , fp.valor_fpagto ')
        .Add('  , fp.valor_recebido')
        .Add('  , fp.prazo_01     ')
        .Add('  , fp.prazo_02     ')
        .Add('  , fp.prazo_03     ')
        .Add('  , fp.prazo_04     ')
        .Add('  , fp.prazo_05     ')
        .Add('  , fp.prazo_06     ')
        .Add('  , fp.prazo_07     ')
        .Add('  , fp.prazo_08     ')
        .Add('  , fp.prazo_09     ')
        .Add('  , fp.prazo_10     ')
        .Add('  , fp.prazo_11     ')
        .Add('  , fp.prazo_12     ')
        // Antigos campos "lookup" do TIBDataSet
        .Add('  , f.descri              as FormaPagtoDescricao   ')
        .Add('  , c.cond_descricao_full as CondicaoPagtoDescricao')
        .Add('from TBOS_FORMAPAGTO fp ')
        .Add('  left join TBFORMPAGTO f on (f.cod = fp.formapagto)')
        .Add('  left join VW_CONDICAOPAGTO c on (c.cond_cod = fp.condicaopagto)')
      .&End
      .Where('fp.ano      = :ano')
      .Where('fp.controle = :controle')
      .ParamByName('ano', 0)
      .ParamByName('controle', 0)
    .Open;

  FConn.Query.DataSet.AfterOpen := DataSetAfterOpen;
end;

destructor TModelDAOOSFormaPagto.Destroy;
begin
  inherited;
end;

class function TModelDAOOSFormaPagto.New: IModelDAOCustom;
begin
  Result := Self.Create;
end;

procedure TModelDAOOSFormaPagto.SetProviderFlags;
begin
  IgnorarCampoJoin(FConn.Query.DataSet, 'FormaPagtoDescricao');
  IgnorarCampoJoin(FConn.Query.DataSet, 'CondicaoPagtoDescricao');
end;

procedure TModelDAOOSFormaPagto.DataSetAfterOpen(DataSet: TDataSet);
begin
  SetProviderFlags;
end;

{ TModelDAOOSServico }

constructor TModelDAOOSServico.Create;
begin
  inherited Create;
  FConn
    .Query
      .TableName('TBOS_SERVICO')
      .AliasTableName('s')
      .KeyFields('ano;controle;seq')
      .SQL
        .Clear
        .Add('Select               ')
        .Add('    s.ano            ')
        .Add('  , s.controle       ')
        .Add('  , s.seq            ')
        .Add('  , s.empresa        ')
        .Add('  , s.cliente        ')
        .Add('  , s.servico        ')
        .Add('  , s.qtde           ')
        .Add('  , s.unidade        ')
        .Add('  , s.custo          ')
        .Add('  , s.punit          ')
        .Add('  , s.punit_promocao ')
        .Add('  , s.desconto       ')
        .Add('  , s.desconto_valor ')
        .Add('  , s.pfinal         ')
        .Add('  , s.total_custo    ')
        .Add('  , s.total_bruto    ')
        .Add('  , s.total_desconto ')
        .Add('  , s.total_liquido  ')
        .Add('  , s.aprovado       ')
        .Add('  , p.descri         ')
        .Add('  , p.apresentacao   ')
        .Add('  , p.descri_apresentacao')
        .Add('  , u.unp_descricao  ')
        .Add('  , u.unp_sigla      ')
        .Add('  , p.aliquota       ')
        .Add('from TBOS_SERVICO s  ')
        .Add('  left join TBPRODUTO p on (p.cod = s.servico)')
        .Add('  left join TBUNIDADEPROD u on (u.unp_cod = s.unidade)')
      .&End
      .Where('s.ano      = :ano')
      .Where('s.controle = :controle')
      .ParamByName('ano', 0)
      .ParamByName('controle', 0)
    .Open;

  FConn.Query.DataSet.AfterOpen := DataSetAfterOpen;
end;

destructor TModelDAOOSServico.Destroy;
begin
  inherited;
end;

class function TModelDAOOSServico.New: IModelDAOCustom;
begin
  Result := Self.Create;
end;

procedure TModelDAOOSServico.SetProviderFlags;
begin
  IgnorarCampoJoin(FConn.Query.DataSet, 'descri');
  IgnorarCampoJoin(FConn.Query.DataSet, 'apresentacao');
  IgnorarCampoJoin(FConn.Query.DataSet, 'descri_apresentacao');
  IgnorarCampoJoin(FConn.Query.DataSet, 'unp_descricao');
  IgnorarCampoJoin(FConn.Query.DataSet, 'unp_sigla');
  IgnorarCampoJoin(FConn.Query.DataSet, 'aliquota');
end;

procedure TModelDAOOSServico.SequenciaGetText(Sender: TField; var Text: string; DisplayText: Boolean);
begin
  if not Sender.IsNull then
    Text := FormatFloat('00', Sender.DataSet.RecNo);
end;

procedure TModelDAOOSServico.DataSetAfterOpen(DataSet: TDataSet);
begin
  SetProviderFlags;
  FConn.Query.DataSet.FieldByName('SEQ').OnGetText := SequenciaGetText;
end;

{ TModelDAOOSProduto }

constructor TModelDAOOSProduto.Create;
begin
  inherited Create;
  FConn
    .Query
      .TableName('TBOS_PRODUTO')
      .AliasTableName('sp')
      .KeyFields('ano;controle;seq')
      .SQL
        .Clear
        .Add('Select                ')
        .Add('    sp.ano            ')
        .Add('  , sp.controle       ')
        .Add('  , sp.seq            ')
        .Add('  , sp.empresa        ')
        .Add('  , sp.cliente        ')
        .Add('  , sp.produto        ')
        .Add('  , sp.qtde           ')
        .Add('  , sp.unidade        ')
        .Add('  , sp.custo          ')
        .Add('  , sp.punit          ')
        .Add('  , sp.punit_promocao ')
        .Add('  , sp.desconto       ')
        .Add('  , sp.desconto_valor ')
        .Add('  , sp.pfinal         ')
        .Add('  , sp.total_custo    ')
        .Add('  , sp.total_bruto    ')
        .Add('  , sp.total_desconto ')
        .Add('  , sp.total_liquido  ')
        .Add('  , sp.aprovado       ')
        .Add('  , p.descri          ')
        .Add('  , p.apresentacao    ')
        .Add('  , p.descri_apresentacao')
        .Add('  , u.unp_descricao   ')
        .Add('  , u.unp_sigla       ')
        .Add('  , p.aliquota        ')
        .Add('from TBOS_PRODUTO sp  ')
        .Add('  left join TBPRODUTO p on (p.cod = sp.produto)')
        .Add('  left join TBUNIDADEPROD u on (u.unp_cod = sp.unidade)')
      .&End
      .Where('sp.ano      = :ano')
      .Where('sp.controle = :controle')
      .ParamByName('ano', 0)
      .ParamByName('controle', 0)
    .Open;

  FConn.Query.DataSet.AfterOpen := DataSetAfterOpen;
end;

destructor TModelDAOOSProduto.Destroy;
begin
  inherited;
end;

class function TModelDAOOSProduto.New: IModelDAOCustom;
begin
  Result := Self.Create;
end;

procedure TModelDAOOSProduto.SetProviderFlags;
begin
  IgnorarCampoJoin(FConn.Query.DataSet, 'descri');
  IgnorarCampoJoin(FConn.Query.DataSet, 'apresentacao');
  IgnorarCampoJoin(FConn.Query.DataSet, 'descri_apresentacao');
  IgnorarCampoJoin(FConn.Query.DataSet, 'unp_descricao');
  IgnorarCampoJoin(FConn.Query.DataSet, 'unp_sigla');
  IgnorarCampoJoin(FConn.Query.DataSet, 'aliquota');
end;

procedure TModelDAOOSProduto.SequenciaGetText(Sender: TField; var Text: string; DisplayText: Boolean);
begin
  if not Sender.IsNull then
    Text := FormatFloat('00', Sender.DataSet.RecNo);
end;

procedure TModelDAOOSProduto.DataSetAfterOpen(DataSet: TDataSet);
begin
  SetProviderFlags;
  FConn.Query.DataSet.FieldByName('SEQ').OnGetText := SequenciaGetText;
end;

{ TModelDAOOSTecnico }

constructor TModelDAOOSTecnico.Create;
begin
  inherited Create;
  FConn
    .Query
      .TableName('TBOS_TECNICO')
      .AliasTableName('tc')
      .KeyFields('ano;controle;tecnico')
      .SQL
        .Clear
        .Add('Select                    ')
        .Add('    tc.ano                ')
        .Add('  , tc.controle           ')
        .Add('  , tc.tecnico            ')
        .Add('  , tc.usuario            ')
        .Add('  , tc.data_cadastro      ')
        .Add('  , tc.comissao_tipo_lanc ')
        .Add('  , tc.comissao_percentual')
        .Add('  , tc.comissao_valor     ')
        .Add('  , v.nome                ')
        .Add('from TBOS_TECNICO tc      ')
        .Add('  left join TBVENDEDOR v on (v.cod = tc.tecnico)')
      .&End
      .Where('tc.ano      = :ano')
      .Where('tc.controle = :controle')
      .ParamByName('ano', 0)
      .ParamByName('controle', 0)
    .Open;

  FConn.Query.DataSet.AfterOpen := DataSetAfterOpen;
end;

destructor TModelDAOOSTecnico.Destroy;
begin
  inherited;
end;

class function TModelDAOOSTecnico.New: IModelDAOCustom;
begin
  Result := Self.Create;
end;

procedure TModelDAOOSTecnico.SetProviderFlags;
begin
  IgnorarCampoJoin(FConn.Query.DataSet, 'nome');
end;

procedure TModelDAOOSTecnico.DataSetAfterOpen(DataSet: TDataSet);
begin
  SetProviderFlags;
end;

{ TModelDAOOSTitulo }

constructor TModelDAOOSTitulo.Create;
begin
  inherited Create;
  FConn
    .Query
      .TableName('TBCONTREC')
      .AliasTableName('r')
      .KeyFields('anolanc;numlanc')
      .SQL
        .Clear
        .Add('Select               ')
        .Add('    r.anolanc        ')
        .Add('  , r.numlanc        ')
        .Add('  , r.parcela        ')
        .Add('  , r.codbanco       ')
        .Add('  , r.nossonumero    ')
        .Add('  , r.cnpj           ')
        .Add('  , r.tippag         ')
        .Add('  , r.dtemiss        ')
        .Add('  , r.dtvenc         ')
        .Add('  , r.valorrec       ')
        .Add('  , r.percentjuros   ')
        .Add('  , r.percentmulta   ')
        .Add('  , r.percentdesconto')
        .Add('  , r.valorrectot    ')
        .Add('  , r.valorsaldo     ')
        .Add('  , r.dataprocessoboleto')
        .Add('  , r.baixado        ')
        .Add('  , Case when r.baixado = 1 then ''X'' else ''.'' end as baixado_')
        .Add('  , r.dtrec          ')
        .Add('  , r.forma_pagto    ')
        .Add('  , r.status         ')
        // Antigo campo calculado "Lancamento" do TIBDataSet
        .Add('  , lpad(r.anolanc, 4, ''0'') || lpad(r.numlanc, 6, ''0'') as lancamento')
        .Add('from TBCONTREC r     ')
      .&End
      .Where('r.anoos = :ano')
      .Where('r.numos = :controle')
      .OrderBy('r.numlanc')
      .OrderBy('r.parcela')
      .ParamByName('ano', 0)
      .ParamByName('controle', 0)
    .Open;
end;

destructor TModelDAOOSTitulo.Destroy;
begin
  inherited;
end;

class function TModelDAOOSTitulo.New: IModelDAOCustom;
begin
  Result := Self.Create;
end;

{ TModelDAOOSEvento }

constructor TModelDAOOSEvento.Create;
begin
  inherited Create;
  FConn
    .Query
      .TableName('TBOS_EVENTO')
      .AliasTableName('ev')
      .KeyFields('ano;controle;sequencial')
      .SQL
        .Clear
        .Add('Select              ')
        .Add('    ev.ano          ')
        .Add('  , ev.controle     ')
        .Add('  , ev.sequencial   ')
        .Add('  , ev.data_cadastro')
        .Add('  , ev.data_evento  ')
        .Add('  , ev.usuario      ')
        .Add('  , ev.tecnico      ')
        .Add('  , ev.descricao    ')
        .Add('  , ev.evento       ')
        .Add('  , ev.imprimir     ')
        .Add('  , t.nome as tecnico_nome')
        .Add('from TBOS_EVENTO ev ')
        .Add('  left join TBVENDEDOR t on (t.cod = ev.tecnico)')
      .&End
      .Where('ev.ano      = :ano')
      .Where('ev.controle = :controle')
      .OrderBy('ev.data_evento')
      .ParamByName('ano', 0)
      .ParamByName('controle', 0)
    .Open;

  FConn.Query.DataSet.AfterOpen := DataSetAfterOpen;
end;

destructor TModelDAOOSEvento.Destroy;
begin
  inherited;
end;

class function TModelDAOOSEvento.New: IModelDAOCustom;
begin
  Result := Self.Create;
end;

procedure TModelDAOOSEvento.SetProviderFlags;
begin
  IgnorarCampoJoin(FConn.Query.DataSet, 'tecnico_nome');
end;

procedure TModelDAOOSEvento.DataSetAfterOpen(DataSet: TDataSet);
begin
  SetProviderFlags;
end;

end.
