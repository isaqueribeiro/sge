# Tela de login do SGE: visual e desempenho da inicialização

**Início:** 11/12/2026
**Situação:** itens 0, 1, 2, 4, 5, 7, S0 e S1 aplicados, compilados e **commitados em 11/12/2026** (ver seção 6). Demais itens aguardam decisão (ver `PENDENCIAS.md`).
**Base do código:** commit `e0b87ea8` (branch `master`), com a correção de NF-e (`doc/_contexto/2026-12_NFe_TratamentoRetornoSefaz/`) ainda sem commit na mesma pasta.

Arquivos desta pasta:

| Arquivo | Conteúdo |
|---|---|
| `README.md` | Contexto, diagnóstico e proposta (este arquivo) |
| `TESTES.md` | Roteiro de testes para quando as alterações forem aplicadas |
| `PENDENCIAS.md` | Itens da proposta ainda não aplicados e pontos fora do escopo |

---

## 1. Pedido

Melhorar o **visual** da tela de login do SGE e o **tempo** entre abrir o executável e a tela de login aparecer.

## 2. Como a tela é montada

### 2.1 Abertura (`System_SGE/SGE.dpr`, ≈ linhas 366–380)

```
SplashShow(Application);                 // UDMRecursos: cria TFrmAbertura, Show, Sleep(500)
Application.CreateForm(TDMRecursos ...);
Application.CreateForm(TDMBusiness ...); // conexão, upgrade, licença, competências, fdQryUsers
Application.CreateForm(TDMNFe ...);      // emitente, form de configuração ACBr, TfrxDesigner, CST PIS/COFINS
Application.CreateForm(TDataModuleCotacaoCompra ...);
Application.CreateForm(TDataModuleSolicitacaoCompra ...);
SplashFree;
if ExecutarLogin() then                  // TFrmLogin.Create + ShowModal
  Application.CreateForm(TfrmPrinc, frmPrinc);
```

### 2.2 Herança das telas

| Unit | Papel |
|---|---|
| `Sys/View/View.PadraoAbertura.pas` | Form base sem borda. Desenha em runtime a faixa listrada e, opcionalmente, círculos e moldura (`DesenharFormasGeometricas`). Mostra versão, licença e copyright (`LoadInformation`) |
| `Sys/View/View.PadraoLogin.pas` | Campos usuário/senha/empresa, lista de empresas, autenticação |
| `System_SGE/View/View.Login.pas` | SGE: logo (`imgLogo`) e textos (`lblSystemName`, `lblSystemDescription`) |
| `System_SGE/View/View.Abertura.pas` | Splash do SGE, também herda de `View.PadraoAbertura` |

**Atenção:** `View.PadraoAbertura` e `View.PadraoLogin` são herdadas também pelo **PDV, SGI e SGO** (`System_*/View/View.Login.pas` e `View.Abertura.pas`). Qualquer mudança nelas aparece nos quatro sistemas.

## 3. Diagnóstico: desempenho

Confirmado no código em 11/12/2026. Os tempos **não foram medidos**; a ordem de grandeza é estimada.

| # | Ponto | Onde | Observação |
|---|---|---|---|
| D1 | `Sleep(500)` no splash | `Sys/UDMRecursos.pas`, `SplashShow` (≈ 175) | Meio segundo fixo e sem efeito útil |
| D2 | Tabelas de CST PIS e COFINS regravadas a cada abertura | `Sys/UDMNFe.pas`, `GerarTabela_CST_PIS` (≈ 4635) e `_COFINS` (≈ 4730), chamadas no `DataModuleCreate` (≈ 881) | 33 + 33 `EXECUTE PROCEDURE SET_CST_*`, **cada um com `CommitTransaction`** = 66 idas ao servidor e 66 commits. Em rede lenta/servidor remoto é provavelmente o maior custo. Os dados são constantes no fonte |
| D3 | Competências de 5 anos regravadas a cada abertura | `Sys/UDMBusiness.pas`, `GerarCompetencias` (≈ 1377), chamada em `DataModuleCreate` (≈ 5105) | 60 `EXECUTE PROCEDURE SET_COMPETENCIA` + 5 commits |
| D4 | `fdQryUsers.Open` antes do login | `UDMBusiness.pas` ≈ 5114 | Traz **todos os usuários com a coluna `senha`**. **Correção da análise anterior:** a query é usada, sim, por `GetLimiteDescontoUser` (venda, OS, PDV) e `GetUserUpdatePassWord` (`System_SGE/UGeEfetuarLogin.pas`). Não pode ser removida; pode ser aberta depois do login ou substituída por consulta do usuário logado |
| D5 | Licença descriptografada em arquivo | `Sys/Controller/Controller.Licenca.pas`, `CarregarDados` (≈ 262) | Lê as linhas da base, descriptografa, grava `_temp.ini` na pasta do executável, relê com `TIniFile` e apaga. Custo de disco pequeno, mas **expõe a licença em texto puro** enquanto o arquivo existe e falha se a pasta do executável não tiver permissão de escrita (ex.: `Program Files`). Em seguida dispara `Autenticar` em **thread** (Firebase) — não bloqueia a abertura |
| D6 | `TDMNFe` cria objetos que só servem para emitir/configurar | `UDMNFe.pas`, `DataModuleCreate` (≈ 853–879) | `TfrmGeConfigurarNFeACBr.Create(Application)` (form grande, usado como **repositório da configuração** por `LerConfiguracao` e outros: `with ConfigACBr, FileINI do`) e `TfrxDesigner.Create`. `AbrirEmitente` também abre dados na criação |
| D7 | DMs de relatório do SGI criados no SGE sem uso | `SGE.dpr`: `TDataModuleCotacaoCompra` (117 componentes) e `TDataModuleSolicitacaoCompra` (52) | **As instâncias globais não são usadas**: `SGI.Controller.Impressao.CotacaoCompra` e `.SolicitacaoCompra` criam a própria instância (`TDataModule*.Create(nil)`). Nenhuma referência a `DataModuleCotacaoCompra.` / `DataModuleSolicitacaoCompra.` fora delas. Risco de remover do auto-create é baixo |
| D8 | Recurso de versão relido a cada propriedade | `Sys/Controller/Controller.Versao.pas`, `getPropertyValue` (≈ 112) | `GetFileVersionInfoSize` + `GetFileVersionInfo` do executável em toda chamada. `LoadInformation` roda no splash e **de novo a cada `SplashMessage`** (`SetMensagem` só chama `LoadInformation`; a mensagem nem é exibida) |
| D9 | Faixa listrada montada com dezenas de `TShape` | `View.PadraoAbertura.pas`, `DesenharFormasGeometricas` (≈ 103) | Login: ~37 `TShape` (8% da altura) + moldura; cada um é um controle com `Name`, `SendToBack` e repintura. Custo pequeno, mas é o mesmo código que causa o problema visual (V1) |
| D10 | Outras tarefas na criação do `DMBusiness` | `DataModuleCreate` (≈ 4987–5120) | `IdIPWatch.Active := True`, `ControlFBSvr(True)` quando a estação é o servidor, `UpgradeDataBase` (só executa scripts se a versão mudou; consulta `GetVersionDB` sempre), gravação no registro. Medir antes de mexer |

## 4. Diagnóstico: visual

| # | Problema | Onde | Causa |
|---|---|---|---|
| V1 | Faixa listrada sobre os campos (linha da "Senha:"); piora com escala do Windows > 100% | `View.PadraoAbertura.pas` ≈ 272/280 | A faixa é posicionada em **percentual da altura do form** (`Height * 50 / 100`, `Height * 8 / 100` linhas, sobe 1–3 px por linha), enquanto os campos ficam em `Top` fixo do DFM. Com DPI diferente ou altura diferente (Abertura 442, Login 458) a relação muda. As linhas são `TShape` de 1 px criados depois do escalonamento, então não acompanham o DPI como os demais controles |
| V2 | `lblSystemDescription` invisível | `View.PadraoAbertura.dfm` (`Font.Color = clWhite`) | Pensado para ficar sobre a faixa verde; no login a faixa não está atrás dele e o fundo é branco |
| V3 | "Sistema Integrado de Gestão Empresarial/Comerci**all**" | `System_SGE/View/View.Login.dfm` | Erro de digitação |
| V4 | "Usuário" sem dois-pontos | `View.PadraoLogin.dfm`, `lblUsuario.Caption = '&Usuário'` | Os outros rótulos têm ":" |
| V5 | Combo de empresa aceita digitação | `View.PadraoLogin.dfm`, `cmbEmpresa` sem `Style` (padrão `csDropDown`) e com itens de exemplo no DFM | Deveria ser `csDropDownList` |
| V6 | Botão fechar invisível; form sem borda não pode ser arrastado | `View.PadraoAbertura.dfm`, `btnFechar` sem `Glyph`/`Caption`; `BorderStyle = bsNone` | Só fecha com Esc. Não há tratamento de `WM_NCHITTEST` nem arraste |
| V7 | Enter no último campo não entra | `btnEntrar` sem `Default = True` | `FormKeyPress` só pula para o próximo controle |
| V8 | Validação de campos vazios não interrompe | `View.PadraoLogin.pas`, `btnEntrarClick` (≈ 107) / `Destacar` (≈ 123) | `Destacar` só pinta os rótulos de vermelho; `Autenticar` roda mesmo assim. Sem empresa selecionada, `Autenticar` devolve `False` **sem mensagem** |
| V9 | Fonte "Bauhaus 93" no nome/descrição | `View.PadraoAbertura.dfm` | Fonte que vem com o Office, não com o Windows. Em estação sem ela o Windows substitui e o layout muda. Conferir no cliente |
| V10 | Mensagens do splash não aparecem | `View.PadraoAbertura.pas`, `SetMensagem` (≈ 428) | O corpo é `;` + `LoadInformation`; não há label de mensagem |

## 5. Proposta priorizada

Ordem pensada para entregar ganho com pouco risco primeiro. Cada item é independente, salvo indicação.

| Pri. | Item | Arquivos | Ganho | Risco |
|---|---|---|---|---|
| **0** | **Medir**: `TStopwatch` em cada etapa do `SGE.dpr` e dos `DataModuleCreate`, gravando em `_logError\startup_AAAA-MM-DD.log` (ou só em `{$IFDEF DEBUG}` / parâmetro `/tempo`) | `SGE.dpr`, `UDMBusiness.pas`, `UDMNFe.pas`* | Saber onde está o tempo de verdade, no cliente | Muito baixo |
| **1** | Remover o `Sleep(500)` do `SplashShow` (manter `FrmAbertura.Update`) | `UDMRecursos.pas` | 0,5 s fixo | Muito baixo (vale para todos os sistemas que usam o splash) |
| **2** | Tirar `TDataModuleCotacaoCompra` e `TDataModuleSolicitacaoCompra` do auto-create do SGE | `SGE.dpr` (e opções do projeto) | Criação de ~170 componentes | Baixo: as instâncias globais não são usadas (D7). Conferir também SGI/SGO |
| **3** | CST PIS/COFINS: rodar só quando necessário — (a) mover para `UpgradeDataBase`/script de versão, ou (b) `SELECT COUNT(*)` e só gravar se faltar registro, ou (c) um único `EXECUTE BLOCK` com **um** commit | `UDMNFe.pas`* | Até 66 idas ao servidor + 66 commits | Baixo a médio: confirmar que `SET_CST_PIS/COFINS` são "update or insert" e que nenhuma rotina depende da regravação. **Depende do commit da correção de NF-e** (não tocar em `UDMNFe.*` agora) |
| **4** | Competências: gravar só se faltar o ano (ex.: `SELECT` do maior/menor período existente) ou um `EXECUTE BLOCK` com um commit | `UDMBusiness.pas` | 60 chamadas + 5 commits | Baixo: confirmar o comportamento de `SET_COMPETENCIA` na base |
| **5** | Licença: montar o INI em memória (`TMemIniFile` + `SetStrings(FFile)`), sem `_temp.ini` | `Controller.Licenca.pas` | Pequeno em tempo; **ganho de segurança** (licença em texto puro no disco) e funciona sem permissão de escrita na pasta | Baixo. Atenção: `TMemIniFile.ReadDateTime` usa o mesmo formato do `TIniFile`; testar `edDataBloqueio` |
| **6** | `fdQryUsers`: não abrir antes do login; abrir depois do login filtrada pelo usuário logado (ou trocar `GetLimiteDescontoUser`/`GetUserUpdatePassWord` por consulta pontual) | `UDMBusiness.pas` (+ `UDMBusiness.dfm`) | Pequeno/médio (depende do nº de usuários); **tira as senhas de todos os usuários da memória** | Médio: PDV e outras telas chamam essas funções; `Locate` falha silenciosamente se a query estiver fechada → garantir abertura após o login em todos os sistemas |
| **7** | Versão: guardar em cache o bloco de versão (lido uma vez) em `TVersaoController`; `SetMensagem` passar a exibir a mensagem em vez de recarregar tudo | `Controller.Versao.pas`, `View.PadraoAbertura.pas` | Pequeno | Baixo |
| **8** | Layout novo da tela (ver 5.1) e correções V2–V8 | `View.PadraoAbertura.*`, `View.PadraoLogin.*`, `System_SGE/View/View.Login.*` | Visual; ~37 controles a menos | Médio: afeta login e splash do **SGE, PDV, SGI e SGO**. Fazer com a IDE (DFM) e conferir os quatro |
| **9** | `TDMNFe` sob demanda: criar `ConfigACBr` e `fr3Designer` só quando usados (getter `GetConfigACBr`); em etapa posterior, criar o próprio `DMNFe` sob demanda | `UDMNFe.pas`*, `SGE.dpr` e todas as telas que usam `DMNFe` | Potencialmente grande (form de configuração + designer FastReport + abertura do emitente) | **Alto**: `ConfigACBr` é usado como armazenamento da configuração (`with ConfigACBr, FileINI do` em várias rotinas) e `DMNFe` é global em dezenas de telas. Só depois do commit da correção de NF-e e com a medição (item 0) mostrando que compensa |

\* `Sys/UDMNFe.*` tem a correção do retorno da SEFAZ **sem commit e em teste no cliente**. Itens que mexem nele (0 na parte do DMNFe, 3 e 9) ficam para depois do commit.

### 5.1 Layout proposto (item 8)

- Desenhar a faixa listrada no `OnPaint` do form (ou num `TPaintBox` alinhado ao topo) **em pixels escalados** (`ScaleValue`/`MulDiv(..., CurrentPPI, 96)`), ancorada numa posição fixa do layout (abaixo do logo, acima do primeiro campo), em vez de percentuais da altura e dezenas de `TShape`.
- Ou, mais simples: área superior com `TPanel` de cor da marca (`$000E4C28` / `$004FC143`) com logo e nome do sistema, e área inferior branca com os campos. Sem `TShape` em runtime.
- `lblSystemDescription` com cor escura (`$000E4C28`) quando estiver sobre fundo branco; corrigir "Comerciall".
- `lblUsuario` = `&Usuário:`; `cmbEmpresa.Style := csDropDownList` e remover os itens de exemplo do DFM.
- `btnFechar` com glifo (ou `Caption = '✕'`/fonte Segoe MDL2) e cursor de mão; arrastar o form pelo fundo (`WM_NCHITTEST` → `HTCAPTION` fora dos controles) ou borda fina.
- `btnEntrar.Default := True`.
- `btnEntrarClick`: se `Destacar` encontrar campo vazio, focar o primeiro campo vazio e **sair** sem autenticar; mensagem quando não houver empresa.
- Fonte do título: trocar "Bauhaus 93" por fonte do Windows (Segoe UI) ou embutir a imagem do nome no logo.
- Manter os nomes dos componentes (`edtUsuario`, `edtSenha`, `cmbEmpresa`, `btnEntrar`, `lblVersion`, `lblCopyright`), porque as telas filhas dos quatro sistemas herdam e podem referenciá-los.

## 5.2 Análise do splash e do `TDMRecursos` (11/12/2026)

Medições: SplashShow 982 → 545 → 345 ms e TDMRecursos 871 → 552 → 449 ms em três aberturas seguidas, **sem alteração nessas etapas**. A queda indica que boa parte é custo de "primeira vez" (disco/cache do Windows), não do código.

### O que entra na etapa "SplashShow"

Entre a linha "SGE: início" e "SplashShow" estão: `TIniFile.Create('Conexao.ini')`, `Application.Initialize` e `SplashShow` (criação, `Show` e `Update` do `TFrmAbertura`). Dentro da criação:

| Ponto | Observação |
|---|---|
| **Primeira janela VCL do processo** | Quem cria a primeira janela paga custos únicos (tema do Windows, GDI+ do DevExpress usado pelo `TImage` PNG, carga de fontes). Sem o splash esse custo **passaria para o login**, não desapareceria |
| Formas geométricas | Splash do SGE (`TamanhoPadrao`, `CriarLinhasInferiores`, sem círculos): ~30 linhas superiores + ~14 inferiores + moldura ≈ **45 `TShape`**, cada um com `Name` (busca de nome único), `Parent` e `SendToBack`. Custo pequeno (estimado em poucos ms a dezenas de ms) |
| `LoadInformation` | Cria os singletons de versão, personalização (`TIniFile` do `.inf`) e licença (só o objeto) e lê o recurso de versão do executável **3 vezes** (`FileVersion`, `ivRELEASE_DATE`, `LegalCopyright`). O `SGE.exe` tem **81 MB**; `GetFileVersionInfo` lê só os recursos, mas é repetido |
| `SetMensagem` | Cada `SplashMessage` (DMBusiness ×1–2, DMNFe ×1) chama `LoadInformation` de novo: mais ~3 leituras do recurso de versão cada, e a mensagem **não é exibida**. Parte do tempo da etapa "gModelConexao / splash" (80–223 ms) vem daqui |
| `imgLogo` | PNG pequeno no DFM (~10 KB). Irrelevante |

### `TDMRecursos`

| Ponto | Observação |
|---|---|
| Image lists | 8 `TcxImageList` com **484 imagens** (85 × 4 listas "Principal" 32×32/16×16 + 36 × 4 listas "Botões"); `UDMRecursos.dfm` com 3,8 MB. Tudo é decodificado na criação |
| `DataModuleCreate` | `InstalarFonteWindows('BAUHS93.TTF', 'Bauhaus 93')`: o primeiro acesso a `Screen.Fonts` **enumera todas as fontes instaladas** (pode custar dezenas a centenas de ms em estações com muitas fontes). Bug menor: `IndexOf(...) > 0` trata a fonte da posição 0 como ausente |
| **Ordem** | A fonte é instalada **depois** de o splash ser criado. Em estação sem a Bauhaus 93, o splash aparece com a fonte substituta e o login (criado depois) com a Bauhaus |
| Uso antes do login | **Nenhum.** `DMBusiness`, `DMNFe`, splash e login não referenciam `DMRecursos` nem as image lists. As 56 telas que usam as listas são abertas depois do login |

### Observação: alteração do usuário em `View.PadraoAbertura.dfm`

Em 11/12/2026, 13:36, o DFM foi salvo pela IDE com **`Scaled = False`** (e `View.Login.dfm` sem `PixelsPerInch`). Com isso o splash e o login **não escalam** em monitores com escala acima de 100%: tudo fica no tamanho de 96 DPI (menor, mas sem desalinhar a faixa). Vale para SGE, PDV, SGI e SGO. **Decisão do usuário (11/12/2026): manter.** Commitado junto com `System_SGI/UPrinc.dfm`, que recebeu a mesma alteração.

### Proposta

| Pri. | Item | Ganho esperado | Risco |
|---|---|---|---|
| S0 | Medir mais fino: `TempoInicializacao` após `TIniFile`/`Application.Initialize` no `.dpr`, dentro do `SplashShow` (após `Create`, `Show`, `Update`) e no `TDMRecursos.DataModuleCreate` (fonte) | Separar custo de "primeira janela" do código do splash | Muito baixo |
| S1 | Criar o `TDMRecursos` **depois do login**, logo antes do `TfrmPrinc` (`if ExecutarLogin() then begin CreateForm(TDMRecursos); CreateForm(TfrmPrinc) end`), e instalar a fonte Bauhaus **antes** do `SplashShow` | ~0,45–0,9 s a menos até o login. O tempo total até a tela principal não muda (o custo passa para depois do "Entrar") | Baixo/médio: conferir que nada antes do login usa `DMRecursos` (verificado no código: nada) e que o `UPrinc` (troca de usuário) não recria |
| S2 | Item 7: guardar em memória as informações de versão no `TVersaoController` e fazer `SetMensagem` só atualizar um label, sem `LoadInformation` | Dezenas de ms; mensagens do splash passam a aparecer | Baixo (afeta os 4 sistemas) |
| S3 | `InstalarFonteWindows`: trocar a busca em `Screen.Fonts` por `AddFontResourceEx(..., FR_PRIVATE)` direto quando o arquivo existir | Evita a enumeração de fontes | Baixo |
| S4 | Faixa listrada desenhada no `OnPaint` em vez de ~45 `TShape` (parte do item 8) | Pequeno no tempo; resolve V1 | Médio (visual dos 4 sistemas) |

## 5.3 Análise da inicialização do SGI (`System_SGI/SGI.dpr`, 11/12/2026)

```
SplashShow(Application);
Application.CreateForm(TDMRecursos, DMRecursos);
Application.CreateForm(TDMBusiness, DMBusiness);
Application.CreateForm(TDMNFe, DMNFe);
Application.CreateForm(TDMNFSe, DMNFSe);
Application.CreateForm(TDMDados, DMDados);
SplashFree;
if ExecutarLogin() then
  Application.CreateForm(TfrmPrinc, frmPrinc);
```

### O que o SGI já ganha só por recompilar (units compartilhadas, commit `2815b210`)

| Item | Onde |
|---|---|
| 1 – sem `Sleep(500)` | `UDMRecursos.SplashShow` |
| 4 – competências com uma contagem | `UDMBusiness` |
| 5 – licença em memória | `Controller.Licenca` |
| 7 – versão em memória e mensagens no splash | `Controller.Versao`, `View.PadraoAbertura` |
| 0/S0 – medição do splash e do `DMBusiness` | `UDMRecursos`, `UDMBusiness`. Mas o `.dpr` do SGI não tem as chamadas, e como `ExecutarLogin` não encerra mais o registro, cada logoff/login grava mais uma linha |

### O que é próprio do `.dpr` do SGI

| DM | Situação | Uso antes do login |
|---|---|---|
| `TDMRecursos` | Igual ao SGE (8 image lists, 484 imagens) | **Nenhum**: `View.Login.dfm`, `View.Abertura.dfm`, `UDMNFSe.dfm` e `SGE.Model.Dados.dfm` do SGI não referenciam `DMRecursos` |
| `TDMBusiness` | Igual ao SGE | Necessário |
| `TDMNFe` | Igual ao SGE (maior custo) | Bloqueado até o commit da NF-e |
| `TDMNFSe` | `UDMNFSe.dfm` de 160 KB: 3 `TfrxReport` (OS, orçamento, cupom pooler) + 10 queries/datasets; sem `OnCreate` | **Nenhum.** Única referência ao global `DMNFSe.` em todo o código: `Sys/UGeOS.pas` ≈ 4395 (`ImprimirCupomNaoFiscalOS`). `UGeOS` só faz parte do SGI |
| `TDMDados` | `SGE.Model.Dados`: só `TFDConnection` (não conectada, parâmetros fixos do DFM), drivers, transação e script. Criação barata | **Nenhum, e na prática sem uso**: só `TModelConexaoDataSet` o referencia, e `TModelConexaoFactory.DataSet` / `TControllerConexao` não são chamados em lugar nenhum. O SGE e o SGO já vivem sem ele |

### Observação visual

O SGI já resolve o V2 (descrição invisível): `View.Login.FormCreate` e `View.Abertura.FormCreate` do SGI fazem `lblSystemDescription.Font.Color := lblSystemName.Font.Color` quando não há círculos. É a mesma correção a levar para o SGE.

### Proposta para o SGI

| Pri. | Item | Arquivos | Ganho | Risco |
|---|---|---|---|---|
| G1 | Medição no `SGI.dpr`, igual ao SGE (incluindo `TempoInicializacao('TfrmPrinc criado', True)`, que também elimina as linhas extras no logoff/login) | `SGI.dpr` | Saber onde está o tempo no SGI | Muito baixo |
| G2 | `TDMRecursos` depois do login e fonte Bauhaus antes do splash (S1) | `SGI.dpr` | ~0,45–0,9 s antes do login (o custo passa para depois do "Entrar") | Baixo (pré-login conferido) |
| G3 | Tirar `TDMDados` do auto-create | `SGI.dpr` | Pequeno | Baixo (sem uso efetivo); manter a unit no `uses` |
| G4 | `TDMNFSe` sob demanda: tirar do auto-create e, em `UGeOS` antes de `DMNFSe.ImprimirCupomNaoFiscalOS`, criar se `not Assigned(DMNFSe)` | `SGI.dpr`, `Sys/UGeOS.pas` | Criação de 3 relatórios FastReport e ~10 datasets | Baixo/médio: única referência ao global conferida; testar a impressão de cupom da OS |
| G5 | `TDMNFe` sob demanda | — | Maior ganho | Alto; mesmo bloqueio do item 9 |

Arquivos do SGI hoje sem alteração local (só `System_SGI/View/View.CotacaoCompra.dfm` está modificado, salvo pela IDE). `SGI.dpr` em cp1252 com CRLF.

## 6. O que foi alterado

**11/12/2026 — itens 0, 1 e 2.** Sem commit e **não compilado** (compilar no Delphi). Codificação cp1252 e CRLF preservados.

| Item | Arquivo | Alteração |
|---|---|---|
| 0 | `Sys/UDMRecursos.pas` | Nova `TempoInicializacao(aEtapa, aFinalizar = False)` (interface, fora do `{$IFNDEF PRINTER_CUPOM}`). A primeira chamada inicia um `TStopwatch`; cada chamada grava uma linha `data hora | exe | etapa | ms da etapa | ms total` em `<pasta do exe>\_log\inicializacao_AAAA-MM.log` (arquivo mensal, `TextFile` em ANSI). `aFinalizar = True` encerra o registro. Falhas de gravação são ignoradas |
| 0 | `Sys/UDMRecursos.pas` | `ExecutarLogin` chama `TempoInicializacao('Tela de login criada', True)` logo após criar o `TFrmLogin` (antes do `ShowModal`). Novas chamadas de `ExecutarLogin` (troca de usuário em `UPrinc`) não gravam mais nada |
| 0 | `Sys/UDMBusiness.pas` | `DataModuleCreate`: uma chamada após cada etapa (IdIPWatch, Conexao.ini/servidor FB, conexão, `UpgradeDataBase`, `MontarPermissao`, licença, registro do Windows, `GerarCompetencias`, `fdQryUsers`/`fdQryEmpresa`, `gModelConexao`) |
| 0 | `System_SGE/SGE.dpr` | Chamadas no início, após o `SplashShow`, após cada `CreateForm` e após o `SplashFree`. O tempo do `TDMNFe` aparece só no total (não foi instrumentado por dentro porque `Sys/UDMNFe.*` está com a correção de NF-e pendente de commit) |
| 1 | `Sys/UDMRecursos.pas` | `SplashShow` sem o `Sleep(500)`; versão antiga comentada com `{* *}` acima |
| 2 | `System_SGE/SGE.dpr` | `TDataModuleCotacaoCompra` e `TDataModuleSolicitacaoCompra` fora do auto-create (linhas comentadas) |

**11/12/2026 — item 4.** Sem commit e **não compilado**.

| Item | Arquivo | Alteração |
|---|---|---|
| 4 | `Sys/UDMBusiness.pas` | Nova `GerarCompetenciasPeriodo(pAnoInicial, pAnoFinal)` (interface). Faz um `select count(*) from TBCOMPETENCIA where cmp_num between 'AAAA01' and 'AAAA12' and cmp_desc is not null` (a procedure também preenche descrição nula); se todas as competências do intervalo existem, termina. Se falta alguma, executa `SET_COMPETENCIA` para **todos** os meses do intervalo (mesmo efeito da rotina antiga) dentro de um único `EXECUTE BLOCK` e faz um único `CommitTransaction` |
| 4 | `Sys/UDMBusiness.pas` | `DataModuleCreate`: o laço de `GerarCompetencias` (ano −2 a +2) ficou comentado com `{* *}` e foi trocado por `GerarCompetenciasPeriodo(X - 2, X + 2)`. Variável `I` removida (não era mais usada) |

`GerarCompetencias(pAno)` continua igual, porque também é chamada por `UGeCondicaoPagto`, `View.CondicaoPagto` e após carregar a licença (≈ 4975). O literal da faixa vai entre aspas para funcionar com `cmp_num` numérico ou texto.

**11/12/2026 — item 5.** Sem commit e **não compilado**.

| Item | Arquivo | Alteração |
|---|---|---|
| 5 | `Sys/Controller/Controller.Licenca.pas` | `CarregarDados` e `LicencaValida` leem a licença descriptografada com `TMemIniFile.Create(EmptyStr)` + `SetStrings`, sem gravar/reler/apagar `_temp.ini`. Versões antigas comentadas com `{* *}` acima. `CarregarDados` passou a testar `Assigned(aDao)` no `finally` |
| 5 | `Sys/Controller/Controller.Licenca.pas` | Nova função local `NormalizarLinhaLicenca`: tira espaços da linha, do nome e do valor e as aspas que envolvem o valor, imitando a leitura do `TIniFile` (API `GetPrivateProfileString`), para que nenhum campo mude de valor com a troca |

Diferenças possíveis em relação ao `TIniFile` (consideradas baixas): a API do Windows lia o arquivo gravado em ANSI; em memória não há conversão, então acentos em `edEmpresa`/`edEndereco` ficam iguais ou melhores. `ReadDateTime`/`ReadBool` são da mesma classe base (`TCustomIniFile`) e se comportam igual.

**11/12/2026 — S0 e S1 (seção 5.2).** Sem commit e **não compilado**.

| Item | Arquivo | Alteração |
|---|---|---|
| S0 | `System_SGE/SGE.dpr` | Novas medições: `Conexao.ini`, `Application.Initialize`, `Fonte Bauhaus 93`, `Splash: Update` (antes "SplashShow") e, depois do login, `Login confirmado (inclui digitação)`, `TDMRecursos criado` e `TfrmPrinc criado` (este encerra o registro) |
| S0 | `Sys/UDMRecursos.pas` | `SplashShow` registra `Splash: TFrmAbertura criado` e `Splash: Show`. `ExecutarLogin` registra `Tela de login criada` **sem encerrar** o registro (o encerramento passou para o `.dpr` do SGE) |
| S1 | `System_SGE/SGE.dpr` | `InstalarFonteWindows(SYS_BAUHS93, ...)` chamado **antes** do `SplashShow`. `CreateForm(TDMRecursos)` comentado no início e movido para dentro do `if ExecutarLogin()`, logo antes do `TfrmPrinc` |

Conferido antes de mover o `TDMRecursos`: nenhum DFM criado antes do login (`UDMBusiness`, `UDMNFe`, `UGeConfigurarNFeACBr`, splash, login, `View.WaitAMoment`) referencia `DMRecursos` ou as image lists; os globais `gVersaoApp`, `gPersonalizaEmpresa`, `gLicencaSistema`, `gConfiguracoes` e `FormFunction` são criados na seção `initialization` da unit, não no data module. O `TDMRecursos.DataModuleCreate` continua chamando `InstalarFonteWindows` (necessário no PDV/SGI/SGO); no SGE a segunda chamada é barata (lista de fontes já carregada).

**11/12/2026 — item 7 (= S2).** Sem commit e **não compilado**.

| Arquivo | Alteração |
|---|---|
| `Sys/Controller/Controller.Versao.pas` | Novo `CarregarInformacaoVersao` (privado): lê o bloco de versão do executável **uma vez** e guarda em `FBufferVersao` / `FIdiomaVersao`. `getPropertyValue` reescrito para consultar esse bloco em memória (versão antiga comentada com `{* *}`); corrigido o `PChar(Trim(...))` que apontava para string temporária. O arquivo era ASCII puro e passou a ter acentos nos comentários (cp1252), como os demais `.pas` |
| `Sys/View/View.PadraoAbertura.pas` | `SetMensagem` cria (uma vez) um `TLabel` em tempo de execução, alinhado embaixo logo acima de `lblVersion`, com a mesma fonte, e mostra a mensagem com `Update` imediato. **Continua chamando `LoadInformation`**: o splash é criado antes da licença ser carregada, e é essa chamada que preenche "Licenciado para ..." depois do `DMBusiness` (agora barata) |

Efeito: as mensagens "Conectando-se à base de dados...", "Atualizando base de dados..." e "Carregando parâmetros para emissão de NF-e..." passam a aparecer no splash dos 4 sistemas. Conferir a posição visualmente (não sobrepor a faixa inferior nem o logo).

**11/12/2026 — SGI, itens G1 a G4 (seção 5.3).** Compilado e commitado.

| Item | Arquivo | Alteração |
|---|---|---|
| G1 | `System_SGI/SGI.dpr` | Mesmas medições do SGE (`SGI: início` … `TfrmPrinc criado`, que encerra o registro) |
| G2 | `System_SGI/SGI.dpr` | Fonte Bauhaus antes do `SplashShow`; `TDMRecursos` criado dentro do `if ExecutarLogin()`, antes do `TfrmPrinc` |
| G3 | `System_SGI/SGI.dpr` | `CreateForm(TDMDados)` comentado (unit mantida no `uses`) |
| G4 | `System_SGI/SGI.dpr`, `Sys/UGeOS.pas` | `CreateForm(TDMNFSe)` comentado; `TfrmGeOS.FormCreate` cria `DMNFSe := TDMNFSe.Create(Application)` se ainda não existir. Todos os usos do global (`with DMNFe, DMNFSe` em `nmImprimirOrcamentoClick` e `nmImprimirOSClick`, e `ImprimirCupomNaoFiscalOS` no faturamento) são métodos do `TfrmGeOS`; nenhum DFM referencia `DMNFSe` |

Efeito colateral do S0 em PDV, SGI e SGO: como `ExecutarLogin` não encerra mais o registro e esses `.dpr` não foram instrumentados, cada logoff/login nesses sistemas grava mais uma linha "Tela de login criada" no log. Inofensivo; some quando a medição for retirada.

Observações:
- O registro começa na primeira linha do bloco `begin` do `.dpr`: **não inclui** a carga do executável nem as seções `initialization` das units.
- Como a rotina está em `UDMRecursos`/`UDMBusiness`, o PDV, SGI, SGO e o PrinterCupom também passam a gravar as etapas do `DMBusiness` (no PrinterCupom não há `ExecutarLogin`, então o registro não é encerrado, mas só há chamadas na criação do `DMBusiness`).
- Para desligar depois da análise: remover as chamadas ou fazer `TempoInicializacao` sair logo no início.
