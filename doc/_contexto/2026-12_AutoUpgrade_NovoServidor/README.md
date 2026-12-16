# Autoupdate: troca do servidor de atualização (HTTPS)

Data: 11/12/2026. Situação: commitado em 11/12/2026. Importação da tabela IBPT testada no SGE (tela nova); atualizador e demais sistemas **não compilados/testados** com estas alterações.

## Contexto

O servidor de atualização dos sistemas (SGE, SGI, SGO, PDV) muda de `http://www.drhtransparencia.com.br/agil/` para `https://gestaoagil.online/agil/`. O servidor novo só atende em HTTPS: qualquer requisição HTTP recebe **301** para `https://`.

## Como o autoupdate funciona

- **Host:** constante fixa em `Sys/UConstantesDGE.pas` (`DOWNLOAD_URL_*`). Não há INI, banco nem registro. Não há credenciais (HTTP anônimo; `Proxy` e `FTP` vazios nos `.dfm`).
- **Componente:** originalmente `TACBrDownload` (ACBrTCP/Synapse), que segue apenas redirecionamento **302**. Substituído pelo `THTTPClient` em 11/12/2026 (ver abaixo).
- **Disparo:** `TfrmPrinc.AutoUpdateSystem` (`UPrinc.pas` de cada sistema) chama `AtivarUpgradeAutomatico` logo após a abertura (em `TTask`), e o `tmrAutoUpgrade` repete a cada 15 minutos. Há também o botão "Upgrade" no menu.
- **Fluxo:**
  1. `Sys/View/View.AutoUpgrade.pas` baixa `<host>/upgrade/<InternalName>_Upgrade.inf` para `VersaoHTTP_<InternalName>.inf`, compara `#version=` com a versão do executável e mostra `#message={...}`. Erros são ignorados em silêncio.
  2. Se o usuário confirmar, baixa `<host>/upgrade/AtualizarSistemasAgil.exe` como `UpgradeAgil.exe`, executa com o `InternalName` como parâmetro e encerra o sistema.
  3. `AtualizarSistemas/UGrAtualizarSistemas.pas` baixa de novo os `_Upgrade.inf` e **baixa os arquivos listados nas linhas `#url=` do `.inf`**, com backup em `files_bkp\aammdd_hhhmm\`; depois reabre o sistema.
- **Conclusão:** o host compilado define onde ficam o `.inf` e o `AtualizarSistemasAgil.exe`; os executáveis vêm das URLs escritas no `.inf` do servidor.

## Alterações (11/12/2026)

| Arquivo | Alteração |
|---|---|
| `Sys/UConstantesDGE.pas` | Novas constantes `DOWNLOAD_URL_GESTAO_AGIL` (`gestaoagil.online/agil/`), `..._UPGRADE` e `..._DOWNLOAD`. As antigas continuam (usadas pela importação da tabela IBPT) |
| `Sys/View/View.AutoUpgrade.pas` | `URL_EXE`, `URL_INF` e a URL do `AtualizarSistemasAgil.exe` passam a `https://` + `DOWNLOAD_URL_GESTAO_AGIL_UPGRADE`; `ssl_openssl` incluída no `uses` |
| `AtualizarSistemas/UGrAtualizarSistemas.pas` | URL do `_Upgrade.inf` passa a `https://` + `DOWNLOAD_URL_GESTAO_AGIL_UPGRADE` (antes sem esquema); `ssl_openssl` incluída no `uses` |

| `Sys/View/View.IBPT.Importar.pas` (SGE, SGI, PDV) e `Sys/UGeTabelaIBPTImportar.pas` (ainda usada pelo SGO) | Na lista de URLs da tabela IBPT, o item do servidor antigo foi trocado por `https://` + `DOWNLOAD_URL_GESTAO_AGIL_DOWNLOAD` + arquivo, e esse item passou a ser o padrão (antes era o último, `agilsoftwares.com.br`, que hoje devolve 301). O download, antes por `ACBrIBPT.DownloadTabela` (Synapse, exigia OpenSSL para HTTPS), passou em 11/12/2026 para `BaixarTabelaHTTP` (`THTTPClient`): baixa o `.csv` (ANSI, ou UTF-8 se o servidor informar), carrega com `ACBrIBPT.AbrirTabela(TStringList)` e segue para a importação; falhas (status, conexão, arquivo vazio ou sem registros) são avisadas. Opção do Google Drive inalterada (`TWebBrowser`) |

### Remoção das constantes antigas (11/12/2026)

A URL base de atualização e downloads passa a ser **somente** `DOWNLOAD_URL_GESTAO_AGIL`. Foram removidas de `Sys/UConstantesDGE.pas` as constantes `DOWNLOAD_URL_HOME_AUTOMACAO` e `DOWNLOAD_URL_GERASYS_TI_DRH`, com as derivadas `_UPGRADE` e `_DOWNLOAD`. Ajustes decorrentes:

| Arquivo | Ajuste |
|---|---|
| `Sys/View/View.IBPT.Importar.pas` e `Sys/UGeTabelaIBPTImportar.pas` | Opção `homeautomacao.com` retirada da lista de URLs (linha comentada). Restam Google Drive, `gestaoagil.online` (padrão) e `agilsoftwares.com.br` |
| `Sys/lib/UGrAutoUpgrade.pas` | Unit antiga, fora de todos os `.dpr`: URLs trocadas para `https://` + `DOWNLOAD_URL_GESTAO_AGIL_UPGRADE` e `ssl_openssl` no `uses`, para não deixar referência às constantes removidas |
| `Sys/View/View.AutoUpgrade.dfm` | Texto inicial de `lblURLApp`/`lblURLInfo` (só visual; o `FormCreate` sobrescreve) trocado para o servidor novo |

As linhas comentadas de versões anteriores que citam as constantes removidas foram mantidas como histórico; não afetam a compilação.

### Pacotes .zip descompactados automaticamente (11/12/2026)

- `AtualizarSistemas/UGrAtualizarSistemas.pas`: após baixar cada arquivo (`BaixandoArquivos`), `DescompactarArquivo` trata os `*.zip`:
  - `Schemas*.zip` → descompactado em cada pasta de schemas da NF-e configurada no `Conexao.ini` (chave `PathSchemas` das seções `Geral` e `<CNPJ>_Geral`, sem repetir); sem configuração, em `<pasta do executável>\Schemas\` (`ObterPastasSchemas`);
  - demais `*.zip` → descompactados na pasta do executável;
  - o pacote é excluído após a extração; falhas não interrompem a atualização e são listadas numa mensagem ao final.
- O conteúdo do zip deve ficar na **raiz** do pacote (sem subpastas). Usa `System.Zip.TZipFile` (nativo do Delphi, sem 7-Zip).
- O atualizador é sempre baixado de novo do servidor (`UpgradeAgil.exe`), então as estações passam a descompactar assim que o `AtualizarSistemasAgil.exe` novo for publicado.
- Pacote gerado: `Bin/Schemas/Schemas_NFe_v400_2026_1.zip` (os 261 `*.xsd` de `Bin/Schemas`, na raiz do zip). Incluído como `#url2` no `Bin/SGO_Upgrade.inf` (`https://gestaoagil.online/agil/downloads/Schemas_NFe_v400_2026_1.zip`), com a lista renumerada em sequência (`#url1` a `#url19`). O antigo `Schemas_NFe_v400_2022.7z` do servidor antigo não era descompactado pelo atualizador.

Linhas antigas mantidas comentadas, com histórico `IMR - 11/12/2026`.

### Download pelo THTTPClient, no lugar do TACBrDownload (11/12/2026)

**Motivo:** a primeira versão desta troca usava o `ssl_openssl` do Synapse, que exige as DLLs do OpenSSL (`libssl`/`libcrypto`). A NF-e do sistema **não** usa OpenSSL (`SSLLib = libWinCrypt`, `SSLHttpLib = httpWinINet` em `UDMNFe.pas`), então as estações não têm essas DLLs e o HTTPS falharia. Na estação de desenvolvimento funcionaria por acaso (`libssl-1_1.dll` em `SysWOW64`).

**Solução:** `System.Net.HttpClient.THTTPClient` (nativo do Delphi), que no Windows usa o WinHTTP: HTTPS do próprio Windows, sem DLLs, segue redirecionamentos 301/302 e usa o proxy do Windows. O `ssl_openssl` foi retirado das duas units e o `TACBrDownload` dos dois `.dfm`.

| Arquivo | Alteração |
|---|---|
| `Sys/View/View.AutoUpgrade.pas`/`.dfm` | `BaixarHTTP` (THTTPClient; grava em `<arquivo>.part` e só substitui o final com resposta 200 e tamanho conferido; erro em `FErroDownload`), `ReceberDados` (progresso, só na thread principal) e `ExecutarAtualizador` (antes `ACBrDownloadAfterDownload`; abre o atualizador com a pasta do executável como pasta de trabalho). `BaixarInfo` virou função: em falha exclui a cópia local antiga do `.inf` e o sistema não compara versões. O botão "Verificar" e o clique na URL avisam a falha em vez de dizer que não há versão nova. Arquivos gravados na pasta do executável |
| `AtualizarSistemas/UGrAtualizarSistemas.pas`/`.dfm` | `BaixarHTTP` e `ReceberDados` (progresso por `Synchronize`, no máximo a cada 200 ms) no lugar dos eventos do ACBr. `BaixandoVersaoInfo` e `BaixandoArquivos` gravam na pasta do executável e registram as falhas em `FErrosDownload`; ao final, a mensagem de sucesso só aparece sem falhas, senão lista os arquivos não baixados (os atuais são mantidos). `*._dll` é gravado direto como `*.dll` (antes, com a DLL já existente, a renomeação falhava e o arquivo baixado era excluído). `MontarListaURL`: máximo da barra = quantidade de URLs e listas liberadas. `bStop` cancela (`FCancelar`); pausa não existe mais (o botão já ficava oculto). O sistema é reaberto pelo caminho completo |

### Scripts da base publicados como `*._sql` (16/12/2026)

**Motivo:** a CDN da Hostinger (`Server: hcdn`) responde **403** a qualquer URL terminada em `.sql` em `gestaoagil.online`, inclusive de arquivo inexistente (`db/naoexiste.sql` → 403; `db/naoexiste.txt` → 404). A regra é pela extensão, antes de o servidor procurar o arquivo: permissões (`644`) e pastas não interferem. `._sql` e `.zip` passam (404 para inexistentes).

**Decisão do usuário:** manter **um arquivo por versão** (no futuro cada sistema baixará só o `.sql` da sua versão raiz, ex.: `01003600` a partir da 1.0.36.0), publicado com a extensão `._sql`, no mesmo artifício já usado para as DLLs (`._dll`).

| Arquivo | Alteração |
|---|---|
| `AtualizarSistemas/UGrAtualizarSistemas.pas` | `BaixandoArquivos`: `*._sql` é gravado como `*.sql` na pasta do executável (onde `UpgradeDataBase`, em `Sys/UDMBusiness.pas`, procura `00000000.sql`) |
| `Bin/SGE_Upgrade.inf`, `Bin/SGI_Upgrade.inf`, `Bin/SGO_Upgrade.inf` | Linhas `#url…/upgrade/db/*.sql` trocadas para `*._sql`; data/hora do cabeçalho 16/12/2026 16:17:20; `#version` e numeração inalterados. `SGE_PDV_Upgrade.inf` não tem scripts e não foi alterado |
| `_sql/upgrade/01003600.sql` | Renomeado pelo usuário para `01003600._sql` |

**Ordem de publicação:** primeiro o `AtualizarSistemasAgil.exe` recompilado; depois os `.inf` com `._sql`. O atualizador publicado em 11/12/2026 gravaria `01003600._sql` com esse nome, e o `UpgradeDataBase` não o encontraria. O download futuro do script pelo próprio sistema deve seguir a mesma regra (URL `._sql`, gravar `.sql`).

### Verificação automática no SGE e no SGI (16/12/2026)

`Sys/View/View.AutoUpgrade.pas` (usada pelo SGE e pelo SGI; o PDV e o SGO usam a tela antiga):

- **Antes:** `AtivarUpgradeAutomatico` criava a tela e mostrava a confirmação (`ShowConfirmation`) dentro do `TTask` de `AutoUpdateSystem` (`UPrinc` do SGE e do SGI), fora da thread principal; o download do atualizador e o `Application.Terminate` também. Pelo `tmrAutoUpgrade` (15 minutos) rodava na thread principal e, com o servidor fora do ar, a tela ficava parada até o tempo limite da conexão (30 s). Além disso, a global `FrmAutoUpgrade` era liberada sem voltar a `nil`: depois da primeira verificação, `Assigned(FrmAutoUpgrade)` ficava verdadeiro e **as verificações do timer nunca aconteciam**.
- **Agora:** `AtivarUpgradeAutomatico` só garante uma verificação por vez (`FVerificandoUpgrade`, `TInterlocked`) e, se chamada na thread principal, dispara um `TTask`. `VerificarUpgradeAutomatico` faz os downloads (arquivo de versão e atualizador) na thread secundária e leva para a thread principal (`TThread.Synchronize`) a criação e liberação da tela (sem dono, não exibida), a confirmação, o aviso de falha e a execução do atualizador. Se a tela de atualização estiver aberta pelo usuário, a verificação automática não é feita.
- Os `UPrinc` do SGE e do SGI não mudaram. Versão anterior mantida comentada.

Requisito: Windows com TLS 1.2 no WinHTTP (nativo do Windows 8.1 em diante; no Windows 7 depende da atualização KB3140245).

## Situação do servidor novo (verificada em 11/12/2026)

- `https://gestaoagil.online/agil/upgrade/SGE_Upgrade.inf` e `.../AtualizarSistemasAgil.exe` respondem 200.
- **O `.inf` publicado no servidor novo ainda tem todas as linhas `#url=` apontando para `http://www.drhtransparencia.com.br/agil/...`.** Precisa ser corrigido no servidor (ver `PENDENCIAS.md`).
- O `curl` do Windows (schannel) acusou falha na verificação de revogação do certificado; com `--ssl-no-revoke` a conexão funciona. O OpenSSL não faz essa verificação por padrão, mas convém conferir a cadeia do certificado.
