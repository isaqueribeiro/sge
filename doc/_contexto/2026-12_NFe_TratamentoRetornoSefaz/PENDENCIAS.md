# Pendências e ajustes identificados

Itens levantados durante a análise e **ainda não aplicados**. Avaliar após os testes no cliente (`TESTES.md`).

## Prioridade alta

1. ✅ **Commit das alterações** (11/12/2026, a pedido do usuário, com a versão já liberada para teste no cliente): `Sys/UDMNFe.pas`, `Sys/UGeVendaGerarNFe.pas`, `Sys/View/View.Entrada.GerarNFE.pas`, `Sys/View/View.NFE.Importar.pas`, o script `_sql/Recuperar Chave e Protocolo das NF-e (envio sincrono).sql` e, do item 2.2, `Sys/UDMNFe.dfm`, `Sys/UGeVenda.pas`, `Sys/View/View.Entrada.pas`, `Sys/Controller/SGE.Controller.Entrada.pas` e `System_SGE/Controller/SGE.Controller.XML_NFeEnviada.pas`.
2. **`StatusServico` sem proteção** (uma falha de comunicação gera exceção, não retorna `False`, e aparece a mensagem crua de timeout em vez do aviso "Serviço Inoperante!"):
   - ✅ `Sys/UGeVendaGerarNFe.pas` (venda): protegido com `try/except` em 10/12/2026 e compilado.
   - ✅ `Sys/View/View.Entrada.GerarNFE.pas` (entrada): protegido com `try/except` em 10/12/2026 e compilado.
   - ⏭️ `Sys/UGeEntradaEstoqueGerarNFe.pas`: **não alterar**. Unit em descontinuação (substituída por `View/View.Entrada.GerarNFE.pas`).
   - ✅ `Sys/View/View.NFE.Importar.pas` (`btnManifestoClick`, manifestação do destinatário): protegido com `try/except` em 10/12/2026 e compilado.
   - ⏭️ `Sys/UGeImportarNFE.pas` (≈ linha 513): mesmo problema, **não alterado** (tela antiga; a correção foi feita só na `View`).
   - ✅ `System_PDV/UPrinc.pas` (≈ linha 620): já protegido.
2.1. **Recuperar CHAVE e PROTOCOLO das notas emitidas sem eles.** Script pronto: `_sql/Recuperar Chave e Protocolo das NF-e (envio sincrono).sql`.
   - **Causa:** desde o commit `339149a4` (15/10/2025, "Envio da NF-e de forma síncrona"), as NF-e de saída foram autorizadas e o XML autorizado (com `protNFe`) foi gravado em `TBNFE_ENVIADA.XML_FILE`, mas `CHAVE`, `PROTOCOLO` e `TBVENDAS.VERIFICADOR_NFE` ficaram vazios. A correção em `GerarNFeOnLineACBr` resolve as notas novas (NF 1662 é a primeira gravada certa).
   - **Impacto:** `CancelarNFeACBr` monta o evento com `qryNFeEmitidaCHAVE`; cancelamento (e provavelmente CC-e) dessas notas falha ou vai com chave vazia. `VERIFICADOR_NFE` também é lido em consultas do `UDMNFe` (referências de NF-e).
   - **Base do cliente J.R. Comércio (cópia local, 11/12/2026):** 697 notas em 4 empresas (7 + 74 + 281 + 335), de 15/10/2025 a 11/12/2026. Entradas e NFC-e não afetadas.
   - **Script validado na cópia local:** 697 corrigidas em ~2 s; 0 divergências entre `CHAVE`/`PROTOCOLO` e o XML; `STATUS` das vendas inalterado; segunda execução sem alterações (idempotente). Restam 4 notas de 2024 com chave mas sem protocolo, cujo XML não tem `protNFe` (outro caso, verificar individualmente).
   - **Triggers verificados:** `TG_NFE_ATUALIZAR_VENDA` só dispara no INSERT. Em `TBVENDAS`, os `BEFORE UPDATE` (`CAIXA`, `CFOP`, `INDEXVALOR`, `ATUALIZA_CONTRATO`) recalculam campos; na base testada nenhum valor mudaria. O script tem um `select` de diagnóstico desses efeitos para conferir em cada cliente.
   - ✅ **Executado com sucesso na produção do J.R. Comércio** (informado pelo usuário em 11/12/2026).
   - ⏳ Avaliar os demais clientes que receberam a versão com envio síncrono.
2.2. **Telas e consultas que usam `LOTE_NFE_RECIBO` como "NF-e enviada/pendente".** No envio síncrono não há recibo (o retorno traz `protNFe` direto; ACBr `FRecibo := FNFeRetornoSincrono.nRec`, vazio na NF-e). Na base do J.R.: 8.391 notas com recibo antes de 15/10/2025, 2 de 700 depois. Efeitos:
   - Guia "Informações de Envio NF-e" oculta (`TbsInformeNFe.TabVisible`) e "Limpar LOG de Envio" nunca habilitado: `UGeVenda.pas` (≈ 1406, 1435, 2798, `nmPpLimparDadosNFeClick`) e `View/View.Entrada.pas` (≈ 1312, 1327, 2439, 2778). `UGeEntradaEstoque.pas` em descontinuação: não alterar.
   - Recuperação de envio pendente (`UGeVenda` ≈ 2677, `View.Entrada` ≈ 2322) só existe por recibo (`BuscarRetornoReciboNFe`).
   - Bloqueio de cancelamento com envio pendente (`UGeVenda` ≈ 2919) e bloqueio de nova emissão (`DMNFe.fdQryEmissaoNFePendente`, `SGE.Controller.XML_NFeEnviada.ListaNFePendente`) exigem `lote_nfe_recibo is not null`: no síncrono, um envio sem resposta nunca fica "pendente".
   - **Lacuna de fundo:** no síncrono, se o envio fica sem resposta e a consulta da chave também falha, nada é gravado. Uma nova tentativa gera outro `cNF` (chave diferente) com o mesmo número; se a primeira tiver sido autorizada, a SEFAZ rejeita (539, duplicidade com chave diferente).
   - **Proposta:** (1) gravar lote + chave na venda/compra **antes** do `Enviar` (`LOTE_NFE_NUMERO` e `VERIFICADOR_NFE`) e limpar só em rejeição definitiva; (2) critério "enviada" = `LOTE_NFE_NUMERO` preenchido ou `NFE > 0`; "pendente" = `LOTE_NFE_NUMERO` preenchido e `NFE` vazio; (3) recuperação: com recibo → `BuscarRetornoReciboNFe` (legado); sem recibo → consulta pela chave; (4) tirar `lote_nfe_recibo is not null` das consultas de pendência.
   - ✅ **Aplicado e compilado em 11/12/2026.** Detalhes em `README.md`, seção 4. Testes: cenários 15 a 20 de `TESTES.md`.
   - **Fora do escopo:** NFC-e (o PDV grava lote 0 e o lote vem de `ddhhmmss`; segue como antes), `UGeEntradaEstoque.pas` (em descontinuação) e `qryLoteNFePendente` do `UDMNFe.dfm` (já usa só o lote e não é referenciada no código).
   - **A observar:** se o certificado ou a configuração falharem dentro do `Enviar` (antes de transmitir), a consulta da chave também falha e o envio fica pendente. A próxima tentativa mostra o motivo e mantém a pendência até a consulta responder; a saída manual é "Limpar LOG de Envio" (administrador).
3. **Timeout do ACBr.** `LerConfiguracao` não define `ACBrNFe.Configuracoes.WebServices.TimeOut`; vale o padrão de **5000 ms**. Sugestão: 30000 (ou tornar configurável no INI).

## Prioridade média

4. **`RenomearLogXmlEnvioRetornoNF`** (`UDMNFe.pas` ≈ linha 1567): no envio síncrono o retorno se chama `<lote>-pro-lot.xml`, mas a rotina procura `<lote>-rec.xml` e `<recibo>-pro-rec.xml`. O `pro-lot` nunca é renomeado.
5. **NFC-e: `LerConfiguracao` fora do `try`** em `GerarNFCeOnLineACBr`. Um erro ali sobe direto para o PDV. Avaliar envolver `LerConfiguracao` + `ServicoNFCeDisponivel` num `try/except` que preencha `FMensagemErro`.
6. **NFC-e: StatusServico a cada venda.** Aumenta o tempo no caixa e pode gerar rejeição 656 (consumo indevido). Avaliar remover; o `except` já consulta a chave em caso de falha de comunicação.
7. **`GerarNFeACBr` / `GerarNFeEntradaACBr` / `GerarNFCeACBr` tratam as próprias exceções** e só exibem `ShowError`. As funções de envio já se protegem testando `FileNameXML`, mas o ideal seria a geração repassar o erro.
8. **Refatoração:** `NotaDenegada`, `LerRetornoSefaz` e `ConsultarSituacaoNaSefaz` estão repetidas nas três funções. Podem virar métodos privados do `TDMNFe`, ficando em cada função só o `RegistrarNota`.
9. **Erro de banco dentro de `RegistrarNota`** após uma autorização: o `except` chama `RegistrarNota` de novo; se falhar outra vez, a exceção sobe para o chamador. A nota continua autorizada na SEFAZ. Caso raro.

## Conformidade do XML (NF-e modelo 55, `GerarNFeACBr`)

10. **`dhEmi` e `dhSaiEnt` sem hora** (`T00:00:00`): `Ide.dEmi := GetDateDB` e `Ide.dSaiEnt` montado só com a data. Na versão 4.00 o `hSaiEnt` não é usado. A variável `DtHoraEmiss` é calculada e não é usada.
11. **`Ide.indPres` não informado** (vai 0, "Não se aplica") e sem `indIntermed`.
12. **Órgão público como destinatário:** hoje sai `indIEDest=2` (isento) e `indFinal=0`. O usual para compra de uso próprio é `indIEDest=9` e `indFinal=1`. `indFinal=1` só é definido para pessoa física.
13. **`infRespTec`** (responsável técnico) não é gerado. Verificar se a SEFA-PA exige (rejeição 972).
14. **`ValidarRegrasdeNegocios`** só é executado quando `GetSolicitaDHSaidaNFe` é verdadeiro.
15. **`SSLHttpLib`**: o `.dfm` usa `httpWinHttp`, mas `LerConfiguracao` força `httpWinINet`. O ACBr recomenda WinHttp.

## Escopo maior (tratar separadamente)

16. **Contingência da NFC-e (`tpEmis = 9`, off-line).** Hoje, se a NFC-e não é autorizada, o PDV finaliza a venda sem documento fiscal (`bConfirmado = False` em `System_PDV/UGeVendaPDV.pas` ≈ linha 1522).
17. **Contingência da NF-e (SVC / EPEC)** não é tratada na emissão online.
