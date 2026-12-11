# Pendências: tela de login e inicialização

A numeração segue a proposta do `README.md`, seção 5. Itens 0, 1 e 2 aplicados em 11/12/2026 (ver `README.md`, seção 6).

## Na fila para analisar

- [ ] **Descrição do sistema não aparece no cliente** (relato e print do usuário, 11/12/2026, cliente DISNORTE COMERCIAL, versão 1.0.36.5). No print do cliente:
  - `lblSystemDescription` não aparece abaixo do "SGE" (a área está branca). No designer da IDE o texto aparece em preto, mas o DFM de `View.PadraoAbertura` tem `Font.Color = clWhite` e nem `View.PadraoLogin.dfm` nem `View.Login.dfm` alteram a cor. Hipótese principal: texto branco sobre fundo branco (V2). Conferir por que a IDE mostra preto (form aberto com alteração não salva?).
  - A faixa listrada fica entre o logo e os campos e **cobre o rótulo "Senha:"** e a borda do `edtSenha` (V1). "Usuário" sem dois-pontos (V4).
  - A fonte do título ("SGE") aparece correta, então "Bauhaus 93" parece existir nessa estação (V9).
  - Pedir ao usuário a escala do Windows dessa estação (100%/125%/150%).

- [x] **Splash e `TDMRecursos`**: analisados em 11/12/2026 (`README.md`, seção 5.2). **S0 e S1 aplicados** em 11/12/2026 (não compilados); S2 (= item 7), S3 e S4 aguardando decisão.
- [ ] Testar S1: ✅ login e tela principal com ícones (11/12/2026, 14:23). Faltam logoff/login pelo menu e telas com image lists (cadastros, vendas).
- [ ] **`TfrmPrinc` leva ~2,1 s para ser criado** depois do login (`TESTES.md`, quarta medição). Analisar.
- [ ] Tela "Sobre" (`ShowAbout`, mesmo `View.Abertura`): descrição em branco sobre a faixa listrada e "Comerciall"; a mesma descrição com erro aparece no rodapé da tela principal (texto vem da versão/personalização). Tratar junto com V2/V3.
- [x] **`Scaled = False` em `View.PadraoAbertura.dfm`** (e em `System_SGI/UPrinc.dfm`; `View.Login.dfm` sem `PixelsPerInch`): **mantido por decisão do usuário** em 11/12/2026 e commitado. Splash e login não escalam com a escala do Windows acima de 100% (4 sistemas).

- [x] **Inicialização do SGI** analisada em 11/12/2026 (`README.md`, seção 5.3). **G1–G4 aplicados** em 11/12/2026 (`SGI.dpr`, `UGeOS.pas`), compilados e commitados; G5 bloqueado como o item 9.
- [ ] Testar no SGI: ✅ abertura até a tela principal (log, 15:13). Faltam logoff/login e a tela de OS — imprimir orçamento, imprimir OS e faturar com cupom não fiscal automático.
- [ ] **Tela "Ordens de Serviços" (SGI) não abre: "Database not assigned"** (print do usuário, 11/12/2026, 15:17). **Defeito anterior, sem relação com G4**: `TfrmGeOS` (`Sys/UGeOS.*`) ainda usa IBX — `IbDtstTabela` herdado e mais 7 `TIBDataSet` (`cdsOSEquipamentos`, `cdsOSFormaPagto`, `cdsOSServicos`, `cdsOSProdutos`, `cdsOSTecnicos`, `qryTitulos`, `cdsOSEventos`) — sem `Database` no DFM, e a atribuição `IbDtstTabela.Database := DMBusiness.ibdtbsBusiness` está comentada em `Sys/lib/UGrPadraoCadastro.pas` (≈ 228); o `DMBusiness` não tem mais componente IBX. O `DMNFSe` (só FireDAC) é criado antes e não gera esse erro. A tela precisa ser migrada para FireDAC (ou para uma `View` nova). Enquanto isso, o teste do G4 (impressões da OS) fica pendente.
- [ ] Levar para o SGE a correção do V2 que o SGI já tem (`lblSystemDescription.Font.Color := lblSystemName.Font.Color` no `FormCreate` do login e da abertura).

## Aguardando decisão do usuário

- [x] **0** Medição com `TStopwatch` → `_log\inicializacao_AAAA-MM.log`. Compilado e executado em 11/12/2026; primeira medição em `TESTES.md`. Falta medir fora da IDE e no cliente.
- [x] **1** Remover `Sleep(500)` do `SplashShow`. Compilado e executado em 11/12/2026.
- [x] **2** Tirar os DMs de impressão do SGI do auto-create do SGE. Compilado e executado em 11/12/2026; falta testar a impressão de cotação/solicitação no SGE.
- [x] **Commit** dos itens 0–2, 4, 5, 7, S0 e S1 em 11/12/2026, separado da correção de NF-e. **Não incluído:** `Sys/View/View.PadraoAbertura.dfm` (`Scaled = False` salvo pela IDE) e `System_SGE/View/View.Login.dfm` (sem `PixelsPerInch`), aguardando decisão do usuário.
- [ ] **3** CST PIS/COFINS sob demanda — escolher entre (a) upgrade, (b) contar e gravar só se faltar, (c) `EXECUTE BLOCK` com um commit. Era bloqueado pela correção de NF-e, **commitada em 11/12/2026** (`a08bd848`): pode ser retomado.
- [x] **4** Competências: uma consulta; `EXECUTE BLOCK` com um commit só se faltar alguma (`GerarCompetenciasPeriodo`). Aplicado em 11/12/2026; falta compilar, medir e testar o cenário 12 do `TESTES.md`.
- [x] **5** Licença em memória (`TMemIniFile`), sem `_temp.ini`, em `Controller.Licenca.pas` (`CarregarDados` e `LicencaValida`). Compilado e executado em 11/12/2026 com licença válida, sem `_temp.ini`; faltam os outros casos do cenário 14 (vencida, sem licença, carregar arquivo novo) e o 15.
- [ ] **5.1** `TDMBusiness.NovaLicencaDisponivel` (`UDMBusiness.pas` ≈ 5399, chamada pelo `UPrinc` do SGE, SGI e SGO depois do login) ainda grava `_temp.ini`. Além disso, se o arquivo de licença do INI não existir, o `finally` testa `Assigned(ini)`/`Assigned(Arquivo)` com variáveis locais **não inicializadas** (pode gerar violação de acesso). Proposta: mesma troca por `TMemIniFile` e inicializar as variáveis com `nil`. Fora do caminho até o login; não alterado.
- [ ] **6** `fdQryUsers` aberta só depois do login, filtrada pelo usuário.
- [x] **7** Cache da versão; `SetMensagem` exibir a mensagem. Compilado e confirmado no SGE em 11/12/2026; falta conferir o splash no PDV, SGI e SGO.
- [ ] **8** Layout novo e correções V2–V8 (afeta SGE, PDV, SGI e SGO).
- [ ] **9** `ConfigACBr`/`fr3Designer` (e depois o `DMNFe`) sob demanda. **Bloqueado** até o commit da correção de NF-e; só se a medição justificar.

## A confirmar antes de implementar

- Corpo de `SET_CST_PIS` e `SET_CST_COFINS` na base (não estão em `_sql/`): confirmar que são idempotentes. `SET_COMPETENCIA` conferido em 11/12/2026 (ver `TESTES.md`).
- Se SGI/SGO também auto-criam os DMs de impressão e as tabelas de CST/competências (mesmo `DMBusiness`/`DMNFe`).
- Se a fonte "Bauhaus 93" existe nas estações dos clientes.
- Telas filhas de `View.PadraoLogin` nos quatro sistemas: conferir se referenciam algum componente que o layout novo removeria.

## Fora do escopo (registrar, não alterar agora)

- **`edtSenha.CharCase = ecUpperCase`** em `System_SGE/View/View.Login.dfm`: a senha é convertida para maiúsculas antes de autenticar. Mudar isso pode invalidar as senhas gravadas; exige plano de migração.
- **Credenciais de administrador fixas** em `View.PadraoLogin.FormShow` dentro de `{$IFDEF DEBUG}`. Só valem em compilação DEBUG, mas ficam no fonte versionado. Avaliar ler de variável de ambiente ou arquivo local não versionado. Não copiar os valores para a documentação.
- **`fdQryUsers` traz a coluna `senha` de todos os usuários** para a memória do cliente (ver item 6).
- `View.PadraoAbertura.FormCreate` liga `ReportMemoryLeaksOnShutdown := True` incondicionalmente (o login depois troca para `DelphiIsRunning`). Se o usuário fechar no splash/antes do login em produção, pode aparecer o aviso de vazamento.
- `TFrmPadraoLogin.FormCreate` engole erros (`except ;` em volta de `CarregarEmpresa`): se a conexão falhar, a tela abre com o combo vazio e sem aviso.
- `TDMNFe.GerarTabela_CST_PIS` grava o 3º parâmetro com `Ord(TpcnCstIpi(I))` — conferir se o tipo certo seria o de PIS (só verificar; está em `UDMNFe.pas`).
- `TVersaoController.getPropertyValue`: `valorLido := PChar(Trim(valorLido))` aponta para uma string temporária; funciona por acaso. Corrigir junto com o item 7.
- `TLicencaController.Autenticar` roda em thread e atualiza a licença no `OnTerminate`; não bloqueia a abertura, mas não foi analisado quanto a concorrência com a leitura do `FModel`.
