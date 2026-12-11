# Pendências: autoupdate no servidor novo

## Antes de liberar

- [ ] Compilar `SGE`, `SGI`, `SGO`, `SGE_PDV` e `AtualizarSistemasAgil` (código alterado em 11/12/2026, **não compilado**).
- [x] Linhas `#url=` dos `.inf` versionados em `Bin/` (`SGE_Upgrade.inf`, `SGI_Upgrade.inf`, `SGO_Upgrade.inf`, `SGE_PDV_Upgrade.inf`) trocadas para `https://gestaoagil.online/agil/...` (11/12/2026). Os `Bin/VersaoHTTP_*.inf` são só cópias locais baixadas pelo sistema (ignoradas no git) e não precisam ser editados.
- [ ] **Publicar** os quatro `Bin/*_Upgrade.inf` em `https://gestaoagil.online/agil/upgrade/`. Hoje o servidor novo tem SGE, SGI e PDV iguais à versão anterior do repositório (ainda com o host antigo) e **não tem `SGO_Upgrade.inf` (404)**.
- [ ] **Servidor novo bloqueia os scripts do banco:** todos os `upgrade/db/*.sql` respondem **403 Forbidden** (regra do servidor para `.sql`). Liberar o download de `.sql` em `/agil/upgrade/db/`. Sem eles a estação recebe o executável novo sem os scripts de atualização da base.
- [ ] **Arquivos que faltam no servidor novo (404)**, existentes no antigo: `upgrade/SGE_PDV.exe`, `upgrade/lib/mp2032._dll`, `upgrade/lib/LciLR3USB.cat`, `upgrade/lib/LciLR3USB.inf`, `upgrade/lib/iconv._dll`, `upgrade/lib/inpout32._dll`, `upgrade/lib/libxml2._dll`, `upgrade/lib/msxml5._dll`, `upgrade/lib/msxml5r._dll`, `downloads/Schemas_NFe_v400_2022.7z`. O servidor novo diferencia maiúsculas/minúsculas: manter os nomes exatamente como nos `.inf`.
- [ ] Publicar `Bin/Schemas/Schemas_NFe_v400_2026_1.zip` em `https://gestaoagil.online/agil/downloads/` (referenciado nos quatro `.inf`).
- [x] 11/12/2026 18:59: os quatro `Bin/*_Upgrade.inf` com o pacote de schemas, `#url` renumeradas, data/hora do cabeçalho atualizada e `#version` igual à versão atual de cada `.dproj`: SGE 1.0.36.6, SGI 1.0.36.6, SGO 1.0.31.4, PDV 1.0.31.4. **Regra:** toda alteração nesses arquivos atualiza a data/hora e o `#version`.
- [x] 11/12/2026 19:02: SGO e PDV incrementados para **1.0.31.5** (`System_SGO/SGO.dproj`, `System_PDV/SGE_PDV.dproj`: `VerInfo_Build` 4→5 e `FileVersion`) Em 11/12/2026 19:05 o `#version` dos `.inf` voltou para **1.0.31.4**, porque SGO e PDV ainda não serão recompilados: publicar `.inf` com 1.0.31.5 e executável 1.0.31.4 deixaria as estações em ciclo de atualização.
- [ ] **Após recompilar SGO e PDV (1.0.31.5):** mudar `#version=1.0.31.5` em `Bin/SGO_Upgrade.inf` e `Bin/SGE_PDV_Upgrade.inf` (e a data/hora do cabeçalho) e publicar `.inf` e executáveis juntos.
- [ ] **SGE e SGI:** os executáveis em `Bin/` (15:04 e 17:32 de 11/12/2026) são anteriores à troca do servidor no código. Publicar só os recompilados; se um 1.0.36.6 com o host antigo chegar às estações, o próximo terá de ser 1.0.36.7. SGE e SGI: conferir que o executável publicado é o 1.0.36.6 recompilado com o servidor novo (o `Bin/SGE.exe` atual é de 15:04, anterior às alterações).
- [ ] Divergências entre o repositório e o servidor antigo, a decidir antes de publicar: o `#message` de SGE e SGI no servidor antigo fala em "JAN/2026 até JUN/2026" (repositório: 2024 e 2023); `SGI_Upgrade.inf` do repositório está na versão `1.0.36.4`, o publicado em `1.0.36.3`.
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
- `AtivarUpgradeAutomatico` cria form VCL e mostra confirmação dentro de `TTask` (thread secundária).
- ~~O `.inf` é baixado em `.\` (pasta de trabalho)~~: corrigido em 11/12/2026 (tudo na pasta do executável).
- Atualizador (`AtualizarSistemasAgil`), ainda não tratados: `KillTask` encerra os sistemas pelo nome do executável (em servidor de terminal derruba todos os usuários); o instalador põe o sistema em `C:\Program Files (x86)\...` sem dar permissão de escrita e o atualizador roda sem elevação (usuário comum não consegue gravar); `ObterListaURLArquivosHTTP` chama `.Create` sobre listas já criadas; não há verificação de integridade (hash) dos arquivos baixados.
