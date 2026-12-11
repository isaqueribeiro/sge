# Roteiro de testes no cliente (11/12/2026)

Contexto e alterações: ver `README.md`. Ajustes ainda não aplicados: ver `PENDENCIAS.md`.

Sempre que possível, testar em **homologação** (`tpAmb = 2`).

## O que coletar em cada teste

1. **Print da mensagem exibida** (a primeira, logo após confirmar o envio).
2. Os arquivos de log da pasta `PathSalvar` (configuração ACBr, seção Geral), com o número do lote:
   - `<lote>-env-lot.xml` (ou `.xml.nfe` / `.xml.nfce`, se foi renomeado)
   - `<lote>-pro-lot.xml`
3. O registro da nota na **TBNFE**: CHAVE, PROTOCOLO, RECIBO, LOTE_NUM, XML_FILENAME.
4. A numeração atual da série (próximo número), antes e depois do teste.
5. Data/hora do teste (para cruzar com instabilidade da SEFAZ / SVRS).

## Cenários

| # | Cenário | Como provocar | Resultado esperado | Resultado obtido |
|---|---|---|---|---|
| 1 | NF-e saída autorizada | Venda normal | `True`. CHAVE e PROTOCOLO **preenchidos** na TBNFE; XML com `protNFe`; `env-lot` renomeado | **11/12/2026, produção, NF 1/1662, lote 1662.** SEFAZ: `104` + `protNFe` `100`, protocolo 215260070087187 (11:19:08). `env-lot` renomeado para `.xml.nfe`; `pro-lot` **não** renomeado (pendência 4). Consulta da chave às 11:19:27 confirmou `100` com o mesmo protocolo. Nota cancelada em seguida pelo usuário (`ped-sta` + consulta de 11:19:26–27 vêm de `CancelarNFeACBr`). **Base conferida: OK** (ver Resultados) |
| 2 | NF-e saída rejeitada | Cliente com IE inválida/ausente indevida, ou NCM inexistente | Mensagem tratada (SINTEGRA/CCC ou "validar dados"), **sem** "List index out of bounds". Numeração **não** avança | |
| 3 | Duplicidade (204) | Reenviar a mesma chave (ex.: voltar o número da série após uma autorização) | Recupera o protocolo pela consulta da chave e registra como autorizada | |
| 4 | Sem resposta da SEFAZ | Derrubar a rede logo após confirmar o envio | Consulta a chave. Se autorizada, registra; se não, mostra o erro de comunicação | |
| 5 | Erro antes do envio | Campo obrigatório vazio no cadastro (erro de schema) | Mensagem do erro, `False`, **nada registrado** (guarda `aEnvioIniciado`) | |
| 6 | Erro antes do envio após uma autorização | Emitir uma nota autorizada e, na mesma sessão, provocar o cenário 5 | Não pode registrar a segunda nota como autorizada (antes da guarda, leria o cStat 100 anterior) | |
| 7 | NF-e entrada autorizada | Tela de entrada (`UGeEntradaEstoqueGerarNFe` / `View.Entrada.GerarNFE`) | Igual ao cenário 1 | |
| 8 | NF-e entrada rejeitada | Fornecedor com IE inválida | Igual ao cenário 2, com texto "fornecedor" | |
| 9 | NFC-e autorizada (PDV) | Venda no PDV | CHAVE e PROTOCOLO preenchidos; MODELO = NFC-e | |
| 10 | NFC-e com serviço indisponível | Sem rede no caixa | Aviso "Serviço de NFC-e da SEFAZ indisponível", **sem** a tela crua de timeout; a venda segue sem NFC-e (comportamento atual do PDV) | |
| 11 | NFC-e rejeitada | Produto com NCM inválido | Mensagem tratada, sem "List index out of bounds" | |
| 12 | Nota denegada (se ocorrer) | Difícil de provocar; observar em produção | `Denegada = True` quando `GetPermititNFeDenegada`; numeração avança; protocolo preenchido | |
| 13 | Serviço indisponível ao gerar NF-e | Sem rede ao clicar em gerar, nas telas de venda (`UGeVendaGerarNFe`) e de entrada (`View.Entrada.GerarNFE`) | Aviso "Serviço Inoperante!" com o motivo 4 e o "Detalhe do erro", **sem** a tela crua de timeout | |
| 14 | Serviço indisponível na manifestação | Sem rede ao manifestar uma chave na importação (`View.NFE.Importar`) | Mesmo aviso do cenário 13; não manifesta nem baixa o XML | |
| 15 | Guia de envio após autorização | Abrir uma venda com NF-e emitida após a correção, e uma anterior (com recibo) | Guia "Informações de Envio NF-e" visível nas duas; "Limpar LOG" desabilitado | **11/12/2026, base local:** venda 562 (NF 1662, cancelada, sem recibo) com a guia visível: lote 1662, protocolo, chave e XML preenchidos; "Limpar LOG" desabilitado. Venda 1 (07/01/2025, NF 1061, com recibo): guia visível com lote, recibo, protocolo, chave e XML; "Limpar LOG" desabilitado. **Aprovado** |
| 16 | Envio sem resposta (venda) | Derrubar a rede logo após confirmar o envio, de forma que a consulta da chave também falhe | Mensagem com "O envio ficou registrado como pendente". Venda com `LOTE_NFE_NUMERO` e `VERIFICADOR_NFE` preenchidos e `NFE` vazio. Outra venda: `EmissaoNFE_Pendente` bloqueia, mostrando a **chave** | |
| 17 | Recuperar envio pendente autorizado | Após o cenário 16, se a nota foi autorizada: religar a rede e gerar a NF-e da mesma venda | Sem gerar outra nota: registra a autorizada (mesma chave e número), CHAVE e PROTOCOLO na TBNFE, venda com status NF-e | |
| 18 | Recuperar envio pendente não recebido | Após o cenário 16, se a SEFAZ não recebeu (217): gerar a NF-e da mesma venda | Pendência retirada e nota gerada normalmente (nova chave, mesmo número) | |
| 19 | Rejeição limpa o lote | Repetir o cenário 2 | Após a mensagem, `LOTE_NFE_NUMERO` e `VERIFICADOR_NFE` vazios na venda; nenhuma pendência | |
| 20 | Cancelar venda com envio pendente / Limpar LOG | No estado do cenário 16: tentar cancelar a venda; depois, como administrador, "Limpar LOG de Envio" | Cancelamento bloqueado com a chave na mensagem; "Limpar LOG" habilitado e limpa lote e chave | |

> **11/12/2026:** os cenários 16 a 20 não puderam ser testados na estação de desenvolvimento (sem certificado digital). Versão 1.0.36.4 liberada para teste no cliente.

## Pontos para observar

- **Mensagem de timeout do StatusServico** (`NfeStatusServico4`, erro 12002): as telas de venda, de entrada (`View`) e de importação (`View`) agora estão protegidas. Se a tela crua ainda aparecer, anotar em qual tela e se foi na primeira tentativa ou após uma rejeição. As telas antigas `UGeEntradaEstoqueGerarNFe` e `UGeImportarNFE` **não** foram alteradas.
- **Nota 649 / rejeição 232:** consultar o CNPJ 05.105.127/0001-99 no SINTEGRA-PA ou em `https://dfe-portal.svrs.rs.gov.br/Nfe/Ccc` e verificar se possui IE ativa.
- **INI das estações:** conferir a chave `VersaoNFe` (a NFC-e agora usa `ve400` fixo, mas outras telas ainda leem esse valor).
- **Entrada denegada:** confirmar se o novo comportamento (retornar `True` com `Denegada` quando a empresa permite) é o desejado.

## Resultados

### 11/12/2026: NF-e 1/1662 autorizada (cenário 1)

Arquivos analisados (pasta de logs do cliente, copiados para `Downloads` da estação de desenvolvimento; não versionados):

| Hora | Arquivo | Conteúdo | Origem no código |
|---|---|---|---|
| 11:19:05 | `20261211111905-ped-sta.xml` | Pedido de status | `UGeVendaGerarNFe.btnConfirmarClick` (`StatusServico` protegido) |
| 11:19:06 | `20261211111906-sta.xml` | `107` Serviço em Operação | idem |
| 11:19:07 | `1662-env-lot.xml.nfe` | Lote 1662, `indSinc=1`, NF 1662 | `GerarNFeOnLineACBr` → `ACBrNFe.Enviar`; renomeado por `RegistrarNota` |
| 11:19:07 | `1662-pro-lot.xml` | `104` Lote processado + `protNFe` `100`, nProt 215260070087187 | idem (não renomeado: pendência 4) |
| 11:19:26 | `20261211111926-ped-sta.xml` | Pedido de status (sem o `-sta` de resposta entre os arquivos enviados) | `CancelarNFeACBr` (usuário cancelou a nota logo após a emissão) |
| 11:19:27 | `<chave>-ped-sit.xml` / `<chave>-sit.xml` | Consulta da chave: `100`, mesmo protocolo | `CancelarNFeACBr` (verifica se a nota já está cancelada antes de criar o evento) |

- O envio síncrono funcionou como previsto: `cStat 104` com `protNFe 100`, e `LerRetornoSefaz` encontra chave e protocolo em `NotasFiscais[0]`.
- O `Consultar` complementar de `GerarNFeOnLineACBr` roda logo após o envio (≈ 11:19:08). Os arquivos `-ped-sit`/`-sit` usam o nome da chave e são **sobrescritos** a cada consulta, então os de 11:19:27 vêm de uma segunda consulta.
- A dupla `ped-sta` (11:19:26) + consulta (11:19:27), 20 s depois, **não** faz parte da emissão: o usuário confirmou que cancelou a nota logo após gerá-la, e `CancelarNFeACBr` faz exatamente "status → consulta → evento". Os arquivos do evento de cancelamento (`-ped-eve` / `-eve`) não foram enviados para análise.
- `dhEmi` = `2026-12-11T00:00:00-03:00` e sem `dhSaiEnt`: confirma a pendência 10.
- Destinatário órgão público (Fundo Municipal de Educação) com `indIEDest=2` e `indFinal=0`: autorizado; ver pendência 12.
- `RECIBO` deve ficar vazio na TBNFE: no envio síncrono com `protNFe` a SEFAZ não devolve `nRec`.

#### Conferência na base do cliente (cópia restaurada localmente, consulta só leitura)

| Tabela | Campo | Valor | Situação |
|---|---|---|---|
| `TBNFE_ENVIADA` | `CHAVE` | chave da NF 1662 (44 dígitos) | ✅ Preenchida |
| | `PROTOCOLO` | igual ao `pro-lot` | ✅ Preenchido |
| | `RECIBO` | vazio | ✅ Esperado no síncrono |
| | `LOTE_ANO` / `LOTE_NUM` | 2026 / 1662 | ✅ |
| | `XML_FILE` | contém `protNFe` com `nProt` | ✅ XML autorizado gravado |
| | `HORAEMISSAO` | 11:19:08 | ✅ Bate com `dhRecbto` |
| | `CANCELADA` | 1 | ✅ |
| `TBVENDAS` (2026/562) | `STATUS` | 5 (`STATUS_VND_CAN`) | ✅ |
| | `VERIFICADOR_NFE` | mesma chave | ✅ |
| | `CANCEL_DATAHORA` | 11:19:13 | Hora em que a tela de cancelamento abriu (`Now`); o envio do evento foi às 11:19:26 |
| `TBCONFIGURACAO` | `NFE_NUMERO` / `NFE_LOTE` | 1662 / 1662 | ✅ Próxima nota: 1663 |

**Cenário 1 aprovado.** Achado colateral: 697 NF-e anteriores (4 empresas, desde 15/10/2025) sem CHAVE/PROTOCOLO, recuperadas na cópia local pelo XML gravado. Ver `PENDENCIAS.md`, item 2.1.

