# SGE – Sistema de Gestão Empresarial/Comercial

Instruções para o Claude Code neste repositório. Vale para qualquer estação que clonar o projeto.

## Trabalho em andamento

Antes de começar, verifique `doc/_contexto/`. Cada subpasta guarda o contexto de um estudo ou correção em andamento (diagnóstico, o que foi alterado, roteiro de testes e pendências). **Leia a pasta do assunto antes de propor mudanças** e atualize-a ao final do trabalho.

| Pasta | Assunto | Situação |
|---|---|---|
| `doc/_contexto/2026-12_NFe_TratamentoRetornoSefaz/` | Tratamento do retorno da SEFAZ na emissão de NF-e (saída/entrada) e NFC-e, em `Sys/UDMNFe.pas` | Implementado, compilado e commitado (11/12/2026); aguardando testes no cliente (cenários 16 a 20). Ver `TESTES.md` e `PENDENCIAS.md` |
| `doc/_contexto/2026-12_TelaLogin/` | Visual da tela de login e tempo de inicialização do SGE (`View.PadraoAbertura`, `View.PadraoLogin`, `SGE.dpr`, criação dos data modules) | Itens 0–2, 4, 5, 7, S0 e S1 (medição do tempo, splash, competências, licença em memória, versão em memória, `TDMRecursos` depois do login) compilados e commitados em 11/12/2026. SGI: G1–G4 (mesmos ajustes no `SGI.dpr`, `DMNFSe` sob demanda em `UGeOS`) compilados e commitados em 11/12/2026; falta testar a tela de OS (bloqueada por defeito anterior: IBX sem conexão). Demais aguardam decisão; itens em `UDMNFe.*` aguardam o commit da correção de NF-e. Ver `PENDENCIAS.md` |
| `doc/_contexto/2026-12_SGI_OS_FireDAC/` | Tela de OS do SGI ("Database not assigned"): migração de IBX para FireDAC/MVC (`Sys/View/View.OS`, `SGE.Controller.OS`, `SGE.Model.DAO.OS`; `UGeOS` descontinuada) | Fases 1, 2 e 3 (inclui `UGeOSConfirmaTitulos`, `UGeOSCancelar` e `UGeEquipamento` em FireDAC) escritas em 11/12/2026. SGI compilado uma vez (access violation no `FormCreate`, corrigido e ainda não recompilado). Commitado em andamento em 11/12/2026; falta recompilar e testar. Ver `TESTES.md` e `PENDENCIAS.md` |
| `doc/_contexto/2026-12_AutoUpgrade_NovoServidor/` | Troca do servidor de atualização automática para `https://gestaoagil.online/agil/` (`Sys/UConstantesDGE.pas`, `Sys/View/View.AutoUpgrade.pas`, `AtualizarSistemas/UGrAtualizarSistemas.pas`) e da URL da tabela IBPT (`View.IBPT.Importar`, `UGeTabelaIBPTImportar`). URL base única: `DOWNLOAD_URL_GESTAO_AGIL` (constantes `HOME_AUTOMACAO` e `GERASYS_TI_DRH` removidas); `Bin/*_Upgrade.inf` apontando para o servidor novo | Commitado em 11/12/2026. Download do autoupdate e da tabela IBPT pelo `THTTPClient` (HTTPS do Windows, sem OpenSSL); importação da tabela IBPT testada no SGE. 16/12/2026 (commitado): a CDN da Hostinger bloqueia `.sql` (403), scripts publicados como `*._sql` e gravados como `*.sql` pelo atualizador; `View.AutoUpgrade` (SGE/SGI) com a parte de tela na thread principal e o timer de 15 min funcionando. SGE, SGI e atualizador compilados, executados e publicados com os `.inf` de SGE e SGI. Falta: `.inf` de SGO e PDV no servidor desatualizados (`#version=1.0.31.5`), `SGE_PDV.exe` no servidor, testes e transição. Ver `PENDENCIAS.md` |

Ao abrir um novo assunto, crie `doc/_contexto/AAAA-MM_Assunto/` com `README.md` (contexto, diagnóstico e alterações), `TESTES.md` e `PENDENCIAS.md`, e acrescente uma linha na tabela acima. O restante de `doc/` está no `.gitignore`; apenas `doc/_contexto/` é versionado.

## Forma de trabalho

- **Analisar antes de alterar.** Quando o pedido for "analise", "estude" ou "verifique", não edite arquivos: apresente o diagnóstico e a proposta e aguarde o pedido explícito para aplicar.
- Ao reescrever uma rotina, o padrão adotado é manter a versão antiga comentada com `{* … *}` logo acima da nova. Um comentário de chave termina no primeiro `}`: confira que o trecho comentado **não contém `}`** (ou use `(* … *)` se contiver).
- Mantenha o histórico no cabeçalho da rotina, no padrão já existente (`XXX - dd/mm/aaaa :` seguido da descrição).
- Commit apenas quando pedido. Branch principal: `master`. Remoto: GitHub.
- O usuário compila no Delphi; não há build por linha de comando configurado aqui. Informe sempre que uma alteração não foi compilada.
- **Refatoração em andamento:** as telas antigas `Sys/UGe*.pas` estão sendo substituídas aos poucos pelas novas em `Sys/View/` (MVC). Quando houver as duas versões de uma tela, corrija apenas a de `Sys/View/`, salvo pedido contrário. Units já confirmadas em descontinuação: `Sys/UGeEntradaEstoqueGerarNFe.pas` (substituída por `Sys/View/View.Entrada.GerarNFE.pas`) e `Sys/UGeOS.pas` (substituída por `Sys/View/View.OS.pas`, 11/12/2026).

## Ambiente

- **Delphi 11.3** (Windows). Grupo de projetos: `GrupoProjeto_SGX.bpg`.
- **ACBr** (NF-e, NFC-e, DANFE FastReport e ESC/POS). Na estação de desenvolvimento principal o fonte fica em `C:\Delphi\_Components\ACBr\Fontes` (pode variar em outras estações). Consulte o fonte do ACBr para confirmar o comportamento do componente, em vez de supor.
- Banco de dados **Firebird** (acesso via FireDAC).

## Estrutura

| Pasta | Conteúdo |
|---|---|
| `Sys/` | Units compartilhadas pelos sistemas (data modules, telas, regras). `Sys/View`, `Controller`, `Model`, `Services`, `Classe` seguem a organização mais recente |
| `System_SGE/` | `SGE.dproj`: sistema de gestão comercial |
| `System_PDV/` | `SGE_PDV.dproj` (frente de caixa / NFC-e) e `PrinterCupom.dproj` |
| `System_SGI/`, `System_SGO/` | Sistemas SGI e SGO |
| `System_ServerREST/` | `AgilServerREST.dproj` |
| `_sql/` | Scripts SQL avulsos; `_sql/upgrade/` contém os scripts de atualização de versão (ex.: `01003600.sql` = versão 1.0.36.0) |
| `doc/` | Documentação de apoio (só `doc/_contexto/` é versionado) |

### Emissão de NF-e / NFC-e

- Central em `Sys/UDMNFe.pas` / `UDMNFe.dfm` (`TDMNFe`, componente `ACBrNFe`).
  - Configuração: `LerConfiguracao` (lê o INI e configura o ACBr; define `ModeloDF := moNFe` e `VersaoDF := ve400`).
  - Geração do XML: `GerarNFeACBr` (saída), `GerarNFeEntradaACBr` (entrada), `GerarNFCeACBr` (NFC-e).
  - Envio: `GerarNFeOnLineACBr`, `GerarNFeEntradaOnLineACBr`, `GerarNFCeOnLineACBr`.
- Telas que chamam a emissão: `Sys/UGeVendaGerarNFe.pas` (venda), `Sys/UGeEntradaEstoqueGerarNFe.pas` e `Sys/View/View.Entrada.GerarNFE.pas` (entrada), `System_PDV/UGeVendaPDV.pas` (NFC-e).
- Envio sempre **síncrono**. No síncrono o ACBr não usa `WebServices.Retorno`: o status da nota está em `WebServices.Enviar` e `NotasFiscais[0].NFe.procNFe`. Detalhes em `doc/_contexto/2026-12_NFe_TratamentoRetornoSefaz/README.md`.

## Codificação dos arquivos (importante)

- A maioria dos `.pas` está em **ANSI / Windows-1252** com quebras **CRLF**. Exceção conhecida: `Sys/UDMNFe.pas` está em **UTF-8 com BOM**.
- `.dfm` em texto ASCII/ANSI.
- Antes de editar, verifique a codificação (`file <arquivo>`). Preserve codificação e quebras de linha:
  - UTF-8: as ferramentas de edição funcionam normalmente.
  - Windows-1252: as ferramentas de edição recusam o arquivo. Converta com `iconv -f cp1252 -t utf-8` para ler e, ao alterar, grave de volta em cp1252 e CRLF. Ou peça ao usuário para editar na IDE.
- Não converta arquivos de codificação sem pedido explícito.

## Não versionar / cuidados

- `.gitignore` já exclui `*.xml`, `*.ini`, `*.dcu`, `*.exe`, `__history` (`*.~*`) e `doc/*` (exceto `doc/_contexto/`).
- XMLs de NF-e e arquivos de log de envio contêm dados de clientes e certificado digital: não copie para o repositório nem para a documentação; apenas referencie o caminho.
- `certif/` contém certificados: não ler conteúdo nem publicar.
