unit SGE.Controller.OS;

(*
  IMR - 11/12/2026 :
    Criação da unit (camada Controller do Controle de OS - Ordens de Serviços),
    no mesmo padrão de "SGE.Controller.Entrada". Substitui os componentes IBX da
    antiga tela "UGeOS": cada tabela de detalhe da OS tem o seu controller e as
    consultas de apoio (títulos pagos, boletos, dados de entrega) deixaram a tela.
*)

interface

uses
  SGE.Controller,
  SGE.Controller.Interfaces,
  SGE.Model.DAO.Interfaces,
  SGE.Model.DAO.Factory;

type
  // Ordem de Serviço (OS)
  TControllerOS = class(TController, IControllerOS)
    private
      FBusca : IModelDAOCustom;
      FEquipamentos,
      FFormasPagto ,
      FServicos    ,
      FProdutos    ,
      FTecnicos    ,
      FTitulos     ,
      FEventos     : IControllerCustom;
      procedure CarregarDetalhe(const aController : IControllerCustom; const aAno : Smallint; const aControle : Integer);
    protected
      constructor Create;
    public
      destructor Destroy; override;
      class function New : IControllerOS;

      procedure CarregarEquipamentos(const aAno : Smallint; const aControle : Integer);
      procedure CarregarFormasPagto(const aAno : Smallint; const aControle : Integer);
      procedure CarregarServicos(const aAno : Smallint; const aControle : Integer);
      procedure CarregarProdutos(const aAno : Smallint; const aControle : Integer);
      procedure CarregarTecnicos(const aAno : Smallint; const aControle : Integer);
      procedure CarregarTitulos(const aAno : Smallint; const aControle : Integer);
      procedure CarregarEventos(const aAno : Smallint; const aControle : Integer);
      procedure AtualizarDadosEntrega(const aDadosEntrega : String);

      function Equipamentos : IControllerCustom;
      function FormasPagto  : IControllerCustom;
      function Servicos     : IControllerCustom;
      function Produtos     : IControllerCustom;
      function Tecnicos     : IControllerCustom;
      function Titulos      : IControllerCustom;
      function Eventos      : IControllerCustom;

      function PossuiTitulosPagos(const aAno : Smallint; const aControle : Integer) : Boolean;
      function BoletosGerados : Boolean;
      function FormaPagtoEmitiBoleto(const aFormaPagto : Integer) : Boolean;
  end;

  // Equipamentos do cliente na OS
  TControllerOSEquipamento = class(TController, IControllerCustom)
    protected
      constructor Create;
    public
      destructor Destroy; override;
      class function New : IControllerCustom;
  end;

  // Formas/Condições de Pagamento da OS
  TControllerOSFormaPagto = class(TController, IControllerCustom)
    protected
      constructor Create;
    public
      destructor Destroy; override;
      class function New : IControllerCustom;
  end;

  // Serviços da OS
  TControllerOSServico = class(TController, IControllerCustom)
    protected
      constructor Create;
    public
      destructor Destroy; override;
      class function New : IControllerCustom;
  end;

  // Produtos/Materiais da OS
  TControllerOSProduto = class(TController, IControllerCustom)
    protected
      constructor Create;
    public
      destructor Destroy; override;
      class function New : IControllerCustom;
  end;

  // Técnicos da OS (comissões)
  TControllerOSTecnico = class(TController, IControllerCustom)
    protected
      constructor Create;
    public
      destructor Destroy; override;
      class function New : IControllerCustom;
  end;

  // Títulos A Receber gerados pela OS
  TControllerOSTitulo = class(TController, IControllerCustom)
    protected
      constructor Create;
    public
      destructor Destroy; override;
      class function New : IControllerCustom;
  end;

  // Eventos (histórico) da OS
  TControllerOSEvento = class(TController, IControllerCustom)
    protected
      constructor Create;
    public
      destructor Destroy; override;
      class function New : IControllerCustom;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  Data.DB;

{ TControllerOS }

constructor TControllerOS.Create;
begin
  inherited Create(TModelDAOFactory.New.OS);
  FBusca := TModelDAOFactory.New.Busca;
end;

destructor TControllerOS.Destroy;
begin
  inherited;
end;

class function TControllerOS.New: IControllerOS;
begin
  Result := Self.Create;
end;

procedure TControllerOS.CarregarDetalhe(const aController: IControllerCustom;
  const aAno : Smallint; const aControle : Integer);
var
  aAnoOS : Integer;
begin
  aAnoOS := aAno;
  aController
    .DAO
    .Close
    .ParamsByName('ano',      aAnoOS)
    .ParamsByName('controle', aControle)
    .Open;
end;

procedure TControllerOS.CarregarEquipamentos(const aAno : Smallint; const aControle : Integer);
begin
  CarregarDetalhe(Equipamentos, aAno, aControle);
end;

procedure TControllerOS.CarregarFormasPagto(const aAno : Smallint; const aControle : Integer);
begin
  CarregarDetalhe(FormasPagto, aAno, aControle);
end;

procedure TControllerOS.CarregarServicos(const aAno : Smallint; const aControle : Integer);
begin
  CarregarDetalhe(Servicos, aAno, aControle);
end;

procedure TControllerOS.CarregarProdutos(const aAno : Smallint; const aControle : Integer);
begin
  CarregarDetalhe(Produtos, aAno, aControle);
end;

procedure TControllerOS.CarregarTecnicos(const aAno : Smallint; const aControle : Integer);
begin
  CarregarDetalhe(Tecnicos, aAno, aControle);
end;

procedure TControllerOS.CarregarTitulos(const aAno : Smallint; const aControle : Integer);
begin
  CarregarDetalhe(Titulos, aAno, aControle);
end;

procedure TControllerOS.CarregarEventos(const aAno : Smallint; const aControle : Integer);
begin
  CarregarDetalhe(Eventos, aAno, aControle);
end;

function TControllerOS.Equipamentos: IControllerCustom;
begin
  if not Assigned(FEquipamentos) then
    FEquipamentos := TControllerOSEquipamento.New;

  Result := FEquipamentos;
end;

function TControllerOS.FormasPagto: IControllerCustom;
begin
  if not Assigned(FFormasPagto) then
    FFormasPagto := TControllerOSFormaPagto.New;

  Result := FFormasPagto;
end;

function TControllerOS.Servicos: IControllerCustom;
begin
  if not Assigned(FServicos) then
    FServicos := TControllerOSServico.New;

  Result := FServicos;
end;

function TControllerOS.Produtos: IControllerCustom;
begin
  if not Assigned(FProdutos) then
    FProdutos := TControllerOSProduto.New;

  Result := FProdutos;
end;

function TControllerOS.Tecnicos: IControllerCustom;
begin
  if not Assigned(FTecnicos) then
    FTecnicos := TControllerOSTecnico.New;

  Result := FTecnicos;
end;

function TControllerOS.Titulos: IControllerCustom;
begin
  if not Assigned(FTitulos) then
    FTitulos := TControllerOSTitulo.New;

  Result := FTitulos;
end;

function TControllerOS.Eventos: IControllerCustom;
begin
  if not Assigned(FEventos) then
    FEventos := TControllerOSEvento.New;

  Result := FEventos;
end;

procedure TControllerOS.AtualizarDadosEntrega(const aDadosEntrega: String);
var
  aScriptSQL : TStringList;
begin
  aScriptSQL := TStringList.Create;
  try
    aScriptSQL.BeginUpdate;
    aScriptSQL.Clear;
    aScriptSQL.Add('Update TBOS Set ');
    aScriptSQL.Add('  DADOS_ENTREGA = ' + QuotedStr(aDadosEntrega));
    aScriptSQL.Add('where ANO       = ' + FDAO.DataSet.FieldByName('ANO').AsInteger.ToString);
    aScriptSQL.Add('  and CONTROLE  = ' + FDAO.DataSet.FieldByName('CONTROLE').AsInteger.ToString);
    aScriptSQL.Add('  and EMPRESA   = ' + QuotedStr(FDAO.DataSet.FieldByName('EMPRESA').AsString));
    aScriptSQL.EndUpdate;

    FDAO.ExecuteScriptSQL(aScriptSQL.Text);
  finally
    FDAO.CommitTransaction;
    aScriptSQL.DisposeOf;
  end;
end;

function TControllerOS.PossuiTitulosPagos(const aAno: Smallint; const aControle: Integer): Boolean;
var
  aRetorno : Boolean;
begin
  aRetorno := False;
  try
    FBusca.DataSet.Close;
    FBusca
      .Clear
      .SQL('Select')
      .SQL('  coalesce(sum(r.valorrectot), 0) as total_pago')
      .SQL('from TBCONTREC r')
      .Where('r.anoos = ' + aAno.ToString)
      .Where('r.numos = ' + aControle.ToString)
      .Open;

    aRetorno := (FBusca.DataSet.FieldByName('total_pago').AsCurrency > 0);
  finally
    FBusca.DataSet.Close;
    Result := aRetorno;
  end;
end;

function TControllerOS.BoletosGerados: Boolean;
var
  aRetorno : Boolean;
begin
  aRetorno := False;
  try
    FBusca.DataSet.Close;
    FBusca
      .Clear
      .SQL('Select')
      .SQL('  b.nossonumero')
      .SQL('from TBCONTREC b')
      .Where('b.cliente = ' + FDAO.DataSet.FieldByName('CLIENTE').AsInteger.ToString)
      .Where('b.anoos   = ' + FDAO.DataSet.FieldByName('ANO').AsInteger.ToString)
      .Where('b.numos   = ' + FDAO.DataSet.FieldByName('CONTROLE').AsInteger.ToString)
      .Where('b.codbanco > 0')
      .Open;

    aRetorno := (Trim(FBusca.DataSet.FieldByName('nossonumero').AsString) <> EmptyStr);
  finally
    FBusca.DataSet.Close;
    Result := aRetorno;
  end;
end;

function TControllerOS.FormaPagtoEmitiBoleto(const aFormaPagto: Integer): Boolean;
var
  aRetorno : Boolean;
begin
  aRetorno := False;
  try
    FBusca.DataSet.Close;
    FBusca
      .Clear
      .SQL('Select distinct')
      .SQL('  r.forma_pagto')
      .SQL('from TBCONTREC r')
      .SQL('  inner join TBFORMPAGTO_CONTACOR f on (f.forma_pagto = r.forma_pagto)')
      .SQL('  inner join TBBANCO_BOLETO c on (c.bco_codigo = f.conta_corrente and c.empresa = r.empresa and c.bco_gerar_boleto = 1)')
      .Where('r.cliente = ' + FDAO.DataSet.FieldByName('CLIENTE').AsInteger.ToString)
      .Where('r.anoos   = ' + FDAO.DataSet.FieldByName('ANO').AsInteger.ToString)
      .Where('r.numos   = ' + FDAO.DataSet.FieldByName('CONTROLE').AsInteger.ToString);

    if (aFormaPagto > 0) then
      FBusca.Where('r.forma_pagto = ' + aFormaPagto.ToString);

    FBusca.Open;

    aRetorno := (FBusca.DataSet.FieldByName('forma_pagto').AsInteger > 0);
  finally
    FBusca.DataSet.Close;
    Result := aRetorno;
  end;
end;

{ TControllerOSEquipamento }

constructor TControllerOSEquipamento.Create;
begin
  inherited Create(TModelDAOFactory.New.OSEquipamento);
end;

destructor TControllerOSEquipamento.Destroy;
begin
  inherited;
end;

class function TControllerOSEquipamento.New: IControllerCustom;
begin
  Result := Self.Create;
end;

{ TControllerOSFormaPagto }

constructor TControllerOSFormaPagto.Create;
begin
  inherited Create(TModelDAOFactory.New.OSFormaPagto);
end;

destructor TControllerOSFormaPagto.Destroy;
begin
  inherited;
end;

class function TControllerOSFormaPagto.New: IControllerCustom;
begin
  Result := Self.Create;
end;

{ TControllerOSServico }

constructor TControllerOSServico.Create;
begin
  inherited Create(TModelDAOFactory.New.OSServico);
end;

destructor TControllerOSServico.Destroy;
begin
  inherited;
end;

class function TControllerOSServico.New: IControllerCustom;
begin
  Result := Self.Create;
end;

{ TControllerOSProduto }

constructor TControllerOSProduto.Create;
begin
  inherited Create(TModelDAOFactory.New.OSProduto);
end;

destructor TControllerOSProduto.Destroy;
begin
  inherited;
end;

class function TControllerOSProduto.New: IControllerCustom;
begin
  Result := Self.Create;
end;

{ TControllerOSTecnico }

constructor TControllerOSTecnico.Create;
begin
  inherited Create(TModelDAOFactory.New.OSTecnico);
end;

destructor TControllerOSTecnico.Destroy;
begin
  inherited;
end;

class function TControllerOSTecnico.New: IControllerCustom;
begin
  Result := Self.Create;
end;

{ TControllerOSTitulo }

constructor TControllerOSTitulo.Create;
begin
  inherited Create(TModelDAOFactory.New.OSTitulo);
end;

destructor TControllerOSTitulo.Destroy;
begin
  inherited;
end;

class function TControllerOSTitulo.New: IControllerCustom;
begin
  Result := Self.Create;
end;

{ TControllerOSEvento }

constructor TControllerOSEvento.Create;
begin
  inherited Create(TModelDAOFactory.New.OSEvento);
end;

destructor TControllerOSEvento.Destroy;
begin
  inherited;
end;

class function TControllerOSEvento.New: IControllerCustom;
begin
  Result := Self.Create;
end;

end.
