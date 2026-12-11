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
| 1 | NF-e saída autorizada | Venda normal | `True`. CHAVE e PROTOCOLO **preenchidos** na TBNFE; XML com `protNFe`; `env-lot` renomeado | |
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

## Pontos para observar

- **Mensagem de timeout do StatusServico** (`NfeStatusServico4`, erro 12002): as telas de venda, de entrada (`View`) e de importação (`View`) agora estão protegidas. Se a tela crua ainda aparecer, anotar em qual tela e se foi na primeira tentativa ou após uma rejeição. As telas antigas `UGeEntradaEstoqueGerarNFe` e `UGeImportarNFE` **não** foram alteradas.
- **Nota 649 / rejeição 232:** consultar o CNPJ 05.105.127/0001-99 no SINTEGRA-PA ou em `https://dfe-portal.svrs.rs.gov.br/Nfe/Ccc` e verificar se possui IE ativa.
- **INI das estações:** conferir a chave `VersaoNFe` (a NFC-e agora usa `ve400` fixo, mas outras telas ainda leem esse valor).
- **Entrada denegada:** confirmar se o novo comportamento (retornar `True` com `Denegada` quando a empresa permite) é o desejado.
