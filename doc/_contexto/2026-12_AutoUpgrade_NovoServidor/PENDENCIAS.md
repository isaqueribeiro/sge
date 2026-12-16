# Pendências: autoupdate no servidor novo

## Antes de liberar

> **SGO e PDV (16/12/2026):** por decisão do usuário, os itens de SGO e PDV (compilação, `.inf` no servidor com `#version=1.0.31.5`, `SGE_PDV.exe` ausente no servidor) ficam pendentes até o fim da refatoração desses projetos. Enquanto isso, estações com SGO ou PDV podem ver uma "versão nova" na verificação automática que não se instala (executáveis publicados em 1.0.31.4).

- [x] 16/12/2026: `SGE`, `SGI` e `AtualizarSistemasAgil` compilados sem erros e executados normalmente (informado pelo usuário). O `AtualizarSistemasAgil.exe` novo (1.368.064 bytes) foi publicado em 16/12/2026 17:57. **Falta compilar `SGO` e `SGE_PDV`.**
- [x] Linhas `#url=` dos `.inf` versionados em `Bin/` (`SGE_Upgrade.inf`, `SGI_Upgrade.inf`, `SGO_Upgrade.inf`, `SGE_PDV_Upgrade.inf`) trocadas para `https://gestaoagil.online/agil/...` (11/12/2026). Os `Bin/VersaoHTTP_*.inf` são só cópias locais baixadas pelo sistema (ignoradas no git) e não precisam ser editados.
- [x] 16/12/2026: `SGE_Upgrade.inf` e `SGI_Upgrade.inf` publicados (iguais aos do repositório, com `._sql`).
- [ ] **`SGO_Upgrade.inf` e `SGE_PDV_Upgrade.inf` no servidor estão desatualizados** (conferido em 16/12/2026): são de 11/12/2026 19:02, com `#version=1.0.31.5` e, no SGO, as URLs `.sql` (bloqueadas pela CDN). O repositório tem `1.0.31.4`. Como os executáveis publicados são 1.0.31.4, as estações do SGO e do PDV podem entrar em ciclo de atualização. Publicar os `.inf` do repositório (ou recompilar SGO e PDV em 1.0.31.5 e publicar `.inf` e executáveis juntos).
- [x] **Scripts do banco (`._sql`):** a CDN da Hostinger responde 403 a toda URL `.sql` (ver `README.md`). 16/12/2026: atualizador gravando `*._sql` como `*.sql`, compilado e publicado; scripts renomeados para `._sql` e os que faltavam enviados no servidor; `.inf` de SGE e SGI publicados com `._sql`.
- [x] 16/12/2026: arquivos de `upgrade/lib/` que faltavam publicados (`mp2032._dll`, `LciLR3USB.cat`, `LciLR3USB.inf`, `iconv._dll`, `inpout32._dll`, `libxml2._dll`, `msxml5._dll`, `msxml5r._dll`); as 35 URLs dos `.inf` de SGE e SGI respondem. **Falta `upgrade/SGE_PDV.exe` (404).**
- [x] (16/12/2026: publicado, responde 200) Publicar `Bin/Schemas/Schemas_NFe_v400_2026_1.zip` em `https://gestaoagil.online/agil/downloads/` (referenciado nos quatro `.inf`).
- [x] 11/12/2026 18:59: os quatro `Bin/*_Upgrade.inf` com o pacote de schemas, `#url` renumeradas, data/hora do cabeçalho atualizada e `#version` igual à versão atual de cada `.dproj`: SGE 1.0.36.6, SGI 1.0.36.6, SGO 1.0.31.4, PDV 1.0.31.4. **Regra:** toda alteração nesses arquivos atualiza a data/hora e o `#version`.
- [x] 11/12/2026 19:02: SGO e PDV incrementados para **1.0.31.5** (`System_SGO/SGO.dproj`, `System_PDV/SGE_PDV.dproj`: `VerInfo_Build` 4→5 e `FileVersion`) Em 11/12/2026 19:05 o `#version` dos `.inf` voltou para **1.0.31.4**, porque SGO e PDV ainda não serão recompilados: publicar `.inf` com 1.0.31.5 e executável 1.0.31.4 deixaria as estações em ciclo de atualização.
- [ ] **Após recompilar SGO e PDV (1.0.31.5):** mudar `#version=1.0.31.5` em `Bin/SGO_Upgrade.inf` e `Bin/SGE_PDV_Upgrade.inf` (e a data/hora do cabeçalho) e publicar `.inf` e executáveis juntos.
- [ ] **SGE e SGI:** os executáveis em `Bin/` (15:04 e 17:32 de 11/12/2026) são anteriores à troca do servidor no código. Publicar só os recompilados; se um 1.0.36.6 com o host antigo chegar às estações, o próximo terá de ser 1.0.36.7. SGE e SGI: conferir que o executável publicado é o 1.0.36.6 recompilado com o servidor novo (o `Bin/SGE.exe` atual é de 15:04, anterior às alterações).
- [x] 16/12/2026: `#message` de SGE e SGI corrigidos ("JAN/2026 até JUN/2026", "Clientes e Fornecedores", "Cadastros").
- [ ] Publicar no servidor novo os executáveis recompilados e o `AtualizarSistemasAgil.exe` novo.
- [x] ~~Garantir as DLLs do OpenSSL~~: desnecessário para o autoupdate desde a troca para `THTTPClient` (11/12/2026), que usa o HTTPS do Windows. O atualizador e a tela de upgrade não usam mais o ACBr/Synapse.
- [x] **Importação da tabela IBPT por HTTPS** (`View.IBPT.Importar`, `UGeTabelaIBPTImportar`): 11/12/2026, download pelo `THTTPClient` (`BaixarTabelaHTTP`) no lugar do `ACBrIBPT.DownloadTabela`; não depende mais do OpenSSL. Não compilado.
- [ ] Executar `TESTES.md`.

## Transição das estações já instaladas

As versões instaladas só conhecem `http://www.drhtransparencia.com.br/agil/upgrade/`. Para que elas cheguem à versão nova:

- [ ] Manter o servidor antigo no ar e publicar nele o `AtualizarSistemasAgil.exe` **novo** (que já busca os `.inf` em `https://gestaoagil.online`) e `.inf` com a versão nova e `#url=` apontando para o servidor novo.
- Alternativa: redirecionamento **302** (não 301) em HTTP do caminho antigo para o novo. O executável antigo (ainda com `TACBrDownload`/Synapse) seguiria o 302, mas o `https://` de destino exige as DLLs do OpenSSL, que as estações não têm: **não usar**. Fica valendo a opção acima (servidor antigo entregando o `AtualizarSistemasAgil.exe` novo por HTTP).
- [ ] Desligar o servidor antigo só quando as estações estiverem na versão nova; depois disso, estações antigas só por instalação manual.

## Relacionadas (fora do escopo desta alteração)

- Tabela IBPT: a cada nova tabela, publicar o `.csv` também em `https://gestaoagil.online/agil/downloads/` (o nome do arquivo vem de `DOWNLOAD_NMFILE_TABELA_IBPT`). Em 11/12/2026 `TabelaIBPT_PA2026.01.csv` já estava lá.
- PDV e SGO: o botão "Upgrade" abre `'frmGeAutoUpgrade'`, nome não registrado (a tela registrada é `'FrmAutoUpgrade'`).
- [x] `AtivarUpgradeAutomatico` criava form VCL e mostrava confirmação dentro de `TTask` (thread secundária): corrigido em 16/12/2026 em `View.AutoUpgrade` (SGE e SGI), **não compilado**; as verificações do timer (15 min) também voltam a acontecer. O PDV e o SGO usam a tela antiga e não foram alterados.
- ~~O `.inf` é baixado em `.\` (pasta de trabalho)~~: corrigido em 11/12/2026 (tudo na pasta do executável).
- Atualizador (`AtualizarSistemasAgil`), análise de 16/12/2026, ainda não tratados: fechar a janela durante o download não é impedido (threads acessam a tela destruída); `bStop` fica sempre oculto, então não há como cancelar; não há restauração automática do `files_bkp\` em falha parcial; listas não liberadas (sem `FormDestroy`); texto "atualizados como sucesso"; se o `InternalName` personalizado no INI não bater com o nome do `.exe`, o atualizador atualiza os quatro sistemas e não reabre nenhum. Anteriores: `KillTask` encerra os sistemas pelo nome do executável (em servidor de terminal derruba todos os usuários); o instalador põe o sistema em `C:\Program Files (x86)\...` sem dar permissão de escrita e o atualizador roda sem elevação (usuário comum não consegue gravar); `ObterListaURLArquivosHTTP` chama `.Create` sobre listas já criadas; não há verificação de integridade (hash) dos arquivos baixados.
