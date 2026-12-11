# SGI: tela de OS migrada de IBX para FireDAC (MVC)

## 1. Contexto e diagnóstico

No SGI, a tela "Ordens de Serviços" (menu Movimentação → OS) não abria e mostrava **"Database not assigned"** (print do usuário em 11/12/2026).

- A tela antiga é `Sys/UGeOS.pas` / `.dfm` (`TfrmGeOS`, herda de `TfrmGrPadraoCadastro`).
- Ela ainda usava **IBX**: o `IbDtstTabela` herdado e mais 7 `TIBDataSet` (`cdsOSEquipamentos`, `cdsOSFormaPagto`, `cdsOSServicos`, `cdsOSProdutos`, `cdsOSTecnicos`, `qryTitulos`, `cdsOSEventos`), com 6 `TIBUpdateSQL`.
- Nenhum desses componentes tinha `Database`. A atribuição `IbDtstTabela.Database := DMBusiness.ibdtbsBusiness` está comentada em `Sys/lib/UGrPadraoCadastro.pas`, e o `DMBusiness` hoje só tem a conexão FireDAC (`fdConexao` / `fdTransacao`).
- Esse defeito já existia antes das alterações de inicialização do SGI (G4 em `doc/_contexto/2026-12_TelaLogin/`).

Outras telas também ainda usam IBX (há cerca de 164 referências a `ibdtbsBusiness`/`ibtrnsctnBusiness` em DFMs de `Sys/` e `System_SGI/`). Elas ficam fora deste assunto (ver `PENDENCIAS.md`).

## 2. Solução adotada

Foi aprovada a opção **"MVC em fases (B)"**, seguindo o padrão de `Sys/View/View.Entrada.pas`:

- **Fase 1 – Model/Controller:** DAOs e controllers da OS e dos seus 7 detalhes.
- **Fase 2 – View:** nova tela `Sys/View/View.OS.pas/.dfm`, herdando de `TViewPadraoCadastro`. A `UGeOS` fica **descontinuada** e não é apagada.
- **Fase 3:** migrar para FireDAC as telas auxiliares que ainda usavam IBX: `UGeOSConfirmaTitulos`, `UGeOSCancelar` e `UGeEquipamento` (feita em 11/12/2026; ver seção 4).

As fases 1 e 2 foram feitas juntas.

## 3. Alterações (11/12/2026, não compiladas)

### Arquivos novos

| Arquivo | Conteúdo |
|---|---|
| `Sys/Model/DAO/SGE.Model.DAO.OS.pas` | `TModelDAOOS` (TBOS + cliente) e os detalhes `TModelDAOOSEquipamento`, `...FormaPagto`, `...Servico`, `...Produto`, `...Tecnico`, `...Titulo` (TBCONTREC, só consulta) e `...Evento`. O SQL é o mesmo dos `TIBDataSet` do DFM antigo, e os detalhes são filtrados por `:ano`/`:controle`. Nas colunas vindas de joins, `ProviderFlags := []`. O `OnGetText` é atribuído no `AfterOpen`: STATUS, EQUIPAMENTO/SEQ (nº da linha) e DEVOLVIDO ("X"). |
| `Sys/Controller/SGE.Controller.OS.pas` | `TControllerOS` (`IControllerOS`) e um controller por detalhe. `Carregar*(aAno, aControle)`, `AtualizarDadosEntrega`, `PossuiTitulosPagos`, `BoletosGerados` e `FormaPagtoEmitiBoleto`: as consultas que estavam na tela usando `DMBusiness.fdQryBusca` passaram para cá. |
| `Sys/View/View.OS.pas` / `.dfm` | `TViewOS`, gerada a partir da `UGeOS`. O DFM é o mesmo, sem os componentes IBX e sem as ligações `DataSet =` dos DataSources de detalhe. Registrada como `'ViewOS'`. Mantém o bloco de criação sob demanda do `DMNFSe` (G4). |

### Como o código da tela foi convertido

| Antes (IBX) | Depois (FireDAC/MVC) |
|---|---|
| Campos persistentes (`IbDtstTabelaSTATUS`, `cdsOSServicosQTDE`…) | `CampoOS('STATUS')`, `CampoServico('QTDE')`, `CampoEquipamento`, `CampoFormaPagto`, `CampoProduto`, `CampoTecnico`, `CampoTitulo`, `CampoEvento` |
| `IbDtstTabela`, `cdsOS…`, `qryTitulos` | `DtSrcTabela.DataSet`, `dtsOS….DataSet`, `dtsTitulos.DataSet` |
| `X.ApplyUpdates` | `GravarAlteracoes(controller)`, que chama `DAO.ApplyUpdates` + `DAO.CommitUpdates` |
| `AbrirTabela*` montando `SelectSQL` | `Controller.Carregar*(ano, controle)` + `TTabelaController…Display(…).Configurar`. Rótulos, formatos e obrigatoriedade foram copiados do DFM antigo. |
| Eventos ligados no DFM (`IbDtstTabelaNewRecord` etc.) | Métodos `DataSetOS…`/`DataSet…NewRecord` ligados no `FormCreate` |
| Campo calculado `Legenda` | Coluna `os.status as legenda` |
| Campo calculado `Lancamento` (títulos) | `lpad(r.anolanc,4,'0') \|\| lpad(r.numlanc,6,'0') as lancamento` |
| Lookups `FormaPagtoDescricao` / `CondicaoPagtoDescricao` | Colunas do SELECT (joins com `TBFORMPAGTO` e `VW_CONDICAOPAGTO`), atualizadas no `BeforePost` da forma de pagamento com `Lookup` em `cdsFormaPagto`/`cdsCondicaoPagto` |
| Reabrir a OS após cancelar (`Close/Open` + `Locate(CampoCodigo…)`) | `FecharAbrirOS` + `Locate('CONTROLE', …)` (`CampoCodigo` é `os.controle` e não serve para `Locate`) |

Também passou a existir `btbtnCancelarClick`: ao cancelar uma inclusão, a `TViewPadraoCadastro` reabre a consulta da OS e a tela recarrega os detalhes do registro corrente (mesmo padrão de `View.Entrada`).

**Mudança de comportamento intencional:** `PossuiTitulosPagos` agora soma `valorrectot` de **todos** os títulos da OS. A versão antiga lia só a primeira linha retornada, sem `sum`.

### Arquivos alterados

- `Sys/Model/DAO/SGE.Model.DAO.Interfaces.pas` e `SGE.Model.DAO.Factory.pas`: funções `OS`, `OSEquipamento`, `OSFormaPagto`, `OSServico`, `OSProduto`, `OSTecnico`, `OSTitulo` e `OSEvento`, dentro de `{$IFDEF SGI}`.
- `Sys/Controller/SGE.Controller.Interfaces.pas` e `SGE.Controller.Factory.pas`: `IControllerOS` e a função `OS`, dentro de `{$IFDEF SGI}`. O define `SGI` existe só no `SGI.dproj` (Base_Win32), então SGE e PDV não precisam das units novas.
- `Sys/UGeOSFormaPagto.pas/.dfm`: usa `View.OS`; as referências `frmGeOS.` passaram a `ViewOS.` (23 no DFM); saíram os casts para `TIBDataSet` (`CamposRequiridos` usa o cast para `TClientDataSet`, como a `TViewPadraoCadastro`).
- `System_SGI/SGI.dpr` e `SGI.dproj`: entram `SGE.Model.DAO.OS`, `SGE.Controller.OS` e `View.OS`; sai `UGeOS`.
- `System_SGI/UPrinc.pas` (`BrBtnOrdemServicoClick`): abre `'ViewOS'` em vez de `'frmGeOS'`.

Codificação preservada: `.pas`/`.dfm` em cp1252 com CRLF; `SGI.dproj` em UTF-8 com BOM.

### Decisões

- **CONTROLE:** continua sendo gerado explicitamente na tela (`GetGeneratorID('GEN_OS_AAAA')`), como antes; o DAO não usa `GeneratorName`.
- **`UGeOS`:** a versão antiga das rotinas continua em `Sys/UGeOS.pas` (descontinuada, fora do `SGI.dpr`). Por isso a `View.OS` não traz cópias comentadas `{* … *}` de cada rotina reescrita.

## 4. Fase 3: telas auxiliares (11/12/2026, não compiladas)

As três telas foram migradas na própria unit, sem DAO/Controller. A versão antiga das rotinas reescritas ficou comentada com `{* … *}` e o histórico `IMR - 11/12/2026` foi colocado no cabeçalho.

- **`Sys/UGeOSConfirmaTitulos.pas/.dfm`:** `qryTitulos` e `updParcela` passaram de `TIBDataSet` para `TFDQuery` (`DMBusiness.fdConexao`/`fdTransacao`). O `qryTitulos` alimenta o `cdsTitulos` pelo `dspTitulos`, e os campos persistentes do `cdsTitulos` foram mantidos. Para que os tipos casem, o `qryTitulos` tem `FormatOptions.MapRules` FmtBCD → BCD e AnsiString → WideString.
- **`Sys/UGeOSCancelar.pas/.dfm`:**
  - `cdsOS` passou a ser um `TFDQuery` só de consulta, com campos dinâmicos (saíram os cerca de 50 campos persistentes e o `updOS`). Os controles da tela usam `DataField` por nome, então não mudaram.
  - `btnCancelarClick` usa `FieldByName` e grava o cancelamento com `DMBusiness.fdConexao.ExecSQL('Update TBOS Set STATUS, CANCEL_DATAHORA, CANCEL_USUARIO, CANCEL_MOTIVO …')` + `CommitTransaction`. São os mesmos campos que o `TIBUpdateSQL` alterava, porque só eles eram editados.
  - Parâmetro `ano` agora com `AsSmallInt` (o `AsShort` é do IBX).
- **`Sys/UGeEquipamento.pas/.dfm`:**
  - Passou a usar o `fdQryTabela`/`fdUpdTabela` herdados da `TfrmGrPadraoCadastro`, no mesmo padrão da `UGeBairro`: `DtSrcTabela.DataSet = fdQryTabela`; `UpdateOptions` com `GEN_CLIENTE_EQUIPAMENTO_ID` (`gpImmediate`), `KeyFields`/`AutoIncFields = CODIGO`; o SQL de INSERT/UPDATE/DELETE vem do `IbUpdTabela`, convertido para `:NEW_x`/`:OLD_x`.
  - Os campos persistentes `IbDtstTabela*` foram renomeados para `fdQryTabela*` (`TIBStringField` → `TStringField`). As colunas de join ficaram com `ProviderFlags = []`.
  - Os eventos `OnNewRecord`/`AfterScroll`/`OnGetText` foram renomeados para `fdQryTabela*`. O `fdQryTabelaNewRecord` chama `inherited`, que preenche `USUARIO`.
  - `FiltarDados` agora monta o `fdQryTabela.SQL`. A API pública (`MostrarTabelaEquipamento`, `SelecionarEquipamento`, `TEquipamentoCliente`) não mudou.

## 5. Correções após o primeiro teste (11/12/2026)

- **Access violation ao abrir a tela** ("Read of address 00000040"; a tela abria depois com as datas 01/01/2012 e a lista vazia):
  - Causa: no `FormCreate` da `View.OS`, ligar o `dtsOSTecnicos` a um dataset já aberto pelo DAO dispara o `dtsOSTecnicosStateChange`. Esse evento lia `CampoOS('ANO')`/`('STATUS')` antes de a `TViewPadraoCadastro` atribuir o `DtSrcTabela.DataSet` (ainda `nil`). A exceção interrompia o `FormCreate` antes do `inherited`.
  - Correção: o cálculo de `BtnTecnicoAtualizarComissao.Enabled` só consulta a OS com `Assigned(DtSrcTabela.DataSet) and DtSrcTabela.DataSet.Active`. Não compilada.
- **Inclusão de OS: "Campo(s) requisitado(s): * LEGENDA" ao gravar.** A coluna `os.status as legenda` vem de um campo NOT NULL, e o FireDAC a marca como `Required`. O `IgnorarCampo` só zerava os `ProviderFlags`. Em `SGE.Model.DAO.OS` as colunas de join/expressão passaram a usar `IgnorarCampoJoin`, que também faz `Required := False`.
- **Inclusão de OS: botões Inserir/Editar de serviço (e produto/evento) desabilitados.** O `DtSrcTabelaStateChange` roda no `Append`, ainda com ANO = 0, e calcula `AutoEdit = False` para os detalhes. Agora o `btbtnIncluirClick` chama `DtSrcTabelaStateChange` de novo depois de preencher ANO/CONTROLE e antes de abrir os detalhes.
