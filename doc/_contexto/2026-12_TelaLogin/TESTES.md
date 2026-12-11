# Roteiro de testes: tela de login e inicialização

Contexto e proposta: ver `README.md`. Nada foi aplicado ainda; este roteiro vale para quando os itens forem implementados.

## Medição (item 0)

O log fica em `<pasta do executável>\_log\inicializacao_AAAA-MM.log`, uma linha por etapa: `data hora | executável | etapa | ms da etapa | total`. Cada abertura começa na linha "SGE: início" e termina em "Tela de login criada".

1. Abrir o sistema **três vezes** em cada ambiente:
   - estação de desenvolvimento com banco local;
   - estação do cliente com banco no servidor da rede;
   - se houver, cliente com banco remoto (VPN/internet).
2. Guardar o log de tempos de cada abertura (primeira abertura fria e as seguintes).
3. Registrar aqui a tabela "etapa × tempo" **antes** e **depois** de cada item aplicado.

### Primeira medição: 11/12/2026, 13:46, estação de desenvolvimento

Build Debug com os itens 0–2 aplicados, banco local, provavelmente executado pela IDE (com depurador, o que deixa a execução mais lenta). Log: `Bin\_log\inicializacao_2026-12.log`.

| Etapa | ms | % |
|---|---:|---:|
| SplashShow (inclui `Application.Initialize`, `TIniFile` e criação do `TFrmAbertura`) | 982 | 16% |
| TDMRecursos criado (`UDMRecursos.dfm` tem ~3,8 MB de image lists) | 871 | 14% |
| DMBusiness: IdIPWatch | 258 | 4% |
| DMBusiness: Conexao.ini / servidor FB | 102 | 2% |
| DMBusiness: conexão com a base | 396 | 7% |
| DMBusiness: UpgradeDataBase | 31 | 1% |
| DMBusiness: licença | 86 | 1% |
| DMBusiness: GerarCompetencias | 348 | 6% |
| DMBusiness: fdQryUsers / fdQryEmpresa | 36 | 1% |
| DMBusiness: gModelConexao / splash | 223 | 4% |
| **TDMNFe criado** | **2.224** | **37%** |
| SplashFree | 138 | 2% |
| Tela de login criada | 372 | 6% |
| **Total até a tela de login** | **6.071** | |

Leitura: o `TDMNFe` é a maior etapa (CST PIS/COFINS, `ConfigACBr`, `TfrxDesigner`, `AbrirEmitente`; o detalhamento interno depende de instrumentar `UDMNFe.pas`, bloqueado até o commit da NF-e). Duas etapas que não estavam no diagnóstico aparecem com peso: criação do splash (~1 s) e do `TDMRecursos` (~0,9 s). As competências custam ~0,35 s **com banco local**; na rede tendem a crescer. Falta medir com o executável fora da IDE e no cliente.

### Segunda medição: 11/12/2026, 13:53, mesma estação, com o item 4

Total **4.494 ms** (antes 6.071). Mas splash (545), `TDMRecursos` (552) e conexão (277) também caíram sem alteração nessas etapas: provavelmente cache de disco/execução mais "quente". Comparar só etapas alteradas.

- **GerarCompetencias: 179 ms** (antes 348). Caiu menos que o esperado (uma consulta deveria levar poucos ms). Hipóteses: (a) a contagem não chega a 60 e o `EXECUTE BLOCK` roda em toda abertura (faltam meses que `SET_COMPETENCIA` não cria, ou a comparação de `cmp_num` não bate); (b) custo de preparar a primeira consulta do `fdQryBusca`. **Verificar** na base: `select count(*) from TBCOMPETENCIA where cmp_num between '2024' || '01' and '2028' || '12'` e o corpo de `SET_COMPETENCIA`.
- TDMNFe: 1.991 ms (antes 2.224), sem alteração nele.
- **Verificado em 11/12/2026** (IBExpert, base J.R. Comércio): a contagem de 202401 a 202812 deu **60**, então o `EXECUTE BLOCK` **não** rodou; os 179 ms são da própria consulta, provavelmente o custo de preparar a primeira consulta do `fdQryBusca` (hipótese b). Acompanhar nas próximas aberturas.
- Corpo de `SET_COMPETENCIA` conferido: insere a competência que falta (descrição `MMM/AAAA` quando vem nula) e, se já existe, só preenche `cmp_desc` quando estiver nulo. Por isso a contagem passou a exigir `cmp_desc is not null`, o que deixa o efeito idêntico ao da rotina antiga (ajuste não compilado).

### Terceira medição: 11/12/2026, 14:01, com o item 5 e o ajuste `cmp_desc`

Total **4.455 ms**. Licença: 65 ms (antes 50–86; o custo é a leitura na base e a descriptografia, não o disco). **Nenhum `_temp.ini`** criado em `Bin\` (cenário 14 parcial: licença válida OK). GerarCompetencias: 190 ms, ainda alto para uma contagem; verificar se `select count(*) ... and cmp_desc is not null` dá 60 na base e quanto a consulta leva no IBExpert. TDMNFe: 2.050 ms (46% do total), é o próximo alvo depois do commit da NF-e.

### Quarta medição: 11/12/2026, 14:23, com S0 e S1 (até a tela principal)

Execução com a máquina visivelmente mais carregada (conexão 1.083 ms, `TDMNFe` 5.236 ms, `Application.Initialize` 207 ms; nas anteriores 250–600, 2.000–3.900 e 33–40). **Variação grande entre execuções**: comparar médias de várias aberturas, de preferência fora da IDE.

| Etapa | ms |
|---|---:|
| Conexao.ini + Application.Initialize | 208 |
| Fonte Bauhaus 93 | 10 |
| Splash: TFrmAbertura criado | 408 |
| Splash: Show | 121 |
| Splash: Update | 181 |
| DMBusiness (todas as etapas) | 2.266 |
| TDMNFe | 5.236 |
| SplashFree + tela de login | 215 |
| **Até a tela de login** | **8.645** |
| Login (digitação do usuário) | 7.953 |
| TDMRecursos (agora depois do login) | 463 |
| **TfrmPrinc criado** | **2.123** |

- S1 funcionou: tela principal abriu com ícones e botões normais (print do usuário).
- Criação do splash (408 ms) é o maior pedaço do splash; com S0 dá para atacar `LoadInformation`/formas (S2/S4).
- **Novo:** a criação da tela principal (`TfrmPrinc`) leva ~2,1 s depois do "Entrar". Ainda não analisada.

### Quinta medição: 11/12/2026, 14:51, com o item 7

Compilação conferida (`.dcu` com `CarregarInformacaoVersao` e `FLblMensagem`). Máquina muito carregada nesta execução (`TDMNFe` 9.751 ms, conexão 971 ms, licença 426 ms), então os totais não servem para comparação. Splash: criado 322 ms, Show 251, Update 47. `TDMRecursos` 546 ms e `TfrmPrinc` 1.748 ms depois do login.

Print do usuário do splash: "Licenciado para DEMONSTRAÇÃO" (nome padrão antes da carga da licença) e **sem mensagem**. É o estado esperado nos primeiros ~2,7 s; durante o `TDMNFe` deveria aparecer "Licenciado para J. R. COMÉRCIO" e "Carregando parâmetros para emissão de NF-e...". **Confirmado** pelo usuário (segundo print): o splash passou a "Licenciado para J. R. COMÉRCIO" e mostrou "Conectando-se à base de dados...". Porém a mensagem ficou **entre** a versão e o copyright. Ajustado em 11/12/2026 (`Top := 0` e `Parent` antes do `Align := alBottom`, para empilhar acima de `lblVersion`). Compilado e **confirmado** pelo usuário: "Carregando parâmetros para emissão de NF-e..." aparece acima da linha de versão. Falta conferir o splash no PDV, SGI e SGO.

### SGI: primeira medição com G1–G4 (11/12/2026, 15:13, base "dimensao")

Compilado e executado até a tela principal (prints do usuário: splash com mensagem, login, tela principal com ícones, "Sobre"). Nenhum `TDMNFSe`/`TDMDados` na abertura.

| Etapa | ms |
|---|---:|
| Conexao.ini + Application.Initialize | 108 |
| Fonte Bauhaus 93 | 10 |
| Splash (criado 154 + Show 242 + Update 167) | 563 |
| DMBusiness (todas as etapas; competências 42 ms) | 974 |
| **TDMNFe** | **4.150** (69% até o login) |
| SplashFree + tela de login | 247 |
| **Até a tela de login** | **6.052** |
| TDMRecursos (depois do login) | 367 |
| TfrmPrinc | 1.428 |

Falta testar no SGI: logoff/login e a tela de OS (imprimir orçamento, imprimir OS, faturar com cupom automático), que agora cria o `DMNFSe`.

### Tabela para as próximas medições

| Etapa | Antes (ms) | Depois (ms) |
|---|---|---|
| SplashShow | | |
| DMRecursos | | |
| DMBusiness (conexão / upgrade / licença / competências / queries) | | |
| DMNFe (emitente / ConfigACBr / designer / CST) | | |
| DMs SGI | | |
| Criação do TFrmLogin | | |
| Total até a tela de login | | |

## Cenários funcionais

| # | Cenário | Resultado esperado | Resultado obtido |
|---|---|---|---|
| 1 | Login normal (usuário, senha, empresa da licença pré-selecionada) | Entra; tela principal abre como antes | |
| 2 | Usuário ou senha vazios, Enter/Entrar | Rótulo em vermelho, foco no campo vazio, **sem** consulta ao banco e sem mensagem de senha inválida | |
| 3 | Senha errada | "Usuário e/ou senha inválido!" e permanece na tela | |
| 4 | Enter no campo empresa | Aciona "Entrar" (`Default`) | |
| 5 | Combo de empresa | Não aceita digitação; lista as empresas da base | |
| 6 | Esc e botão fechar | Fecham o sistema; botão visível | |
| 7 | Arrastar o form (se implementado) | Move a janela | |
| 8 | Escala do Windows 100%, 125%, 150% e 175% | Faixa não cobre nenhum campo; textos legíveis; nada cortado | |
| 9 | Monitor secundário com escala diferente | Igual ao 8 | |
| 10 | Splash e login no **PDV, SGI e SGO** | Mesmo comportamento; sem regressão visual | |
| 11 | Versão nova com script de upgrade | Upgrade roda; tabelas de CST e competências corretas | |
| 12 | Base nova / sem competências do ano seguinte (em base de teste: apagar as competências de um ano futuro sem movimento) | Competências criadas (−2 a +2 anos) num único `EXECUTE BLOCK`; na abertura seguinte a etapa "GerarCompetencias" cai para poucos ms | |
| 13 | Tabela de CST PIS/COFINS vazia ou incompleta | Recriada na abertura (ou no upgrade, conforme a opção escolhida) | |
| 14 | Licença: abrir com licença válida, licença vencida e sem licença | Mesmo comportamento de hoje; **nenhum `_temp.ini`** criado na pasta do executável | |
| 15 | Executável numa pasta sem permissão de escrita | Abre normalmente (licença lida em memória) | |
| 16 | Limite de desconto do usuário na venda, OS e PDV | Mesmo limite de antes (depende do item 6) | |
| 17 | Usuário marcado para alterar senha | Tela de troca de senha aparece após o login (depende do item 6) | |
| 18 | Impressão de cotação e solicitação de compra no SGE | Funciona sem os DMs no auto-create (item 2) | |
| 19 | Emissão de NF-e, NFC-e e configuração ACBr | Sem regressão (itens 3 e 9) | |
| 20 | Estação sem a fonte "Bauhaus 93" | Layout correto (item 8) | |
