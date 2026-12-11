# Pendências e ajustes identificados

Itens levantados durante a análise e **ainda não aplicados**. Avaliar após os testes no cliente (`TESTES.md`).

## Prioridade alta

1. **Commit das alterações** em `Sys/UDMNFe.pas`, `Sys/UGeVendaGerarNFe.pas`, `Sys/View/View.Entrada.GerarNFE.pas` e `Sys/View/View.NFE.Importar.pas`. Fazer depois da validação no cliente.
2. **`StatusServico` sem proteção** (uma falha de comunicação gera exceção, não retorna `False`, e aparece a mensagem crua de timeout em vez do aviso "Serviço Inoperante!"):
   - ✅ `Sys/UGeVendaGerarNFe.pas` (venda): protegido com `try/except` em 10/12/2026 e compilado.
   - ✅ `Sys/View/View.Entrada.GerarNFE.pas` (entrada): protegido com `try/except` em 10/12/2026 e compilado.
   - ⏭️ `Sys/UGeEntradaEstoqueGerarNFe.pas`: **não alterar**. Unit em descontinuação (substituída por `View/View.Entrada.GerarNFE.pas`).
   - ✅ `Sys/View/View.NFE.Importar.pas` (`btnManifestoClick`, manifestação do destinatário): protegido com `try/except` em 10/12/2026 e compilado.
   - ⏭️ `Sys/UGeImportarNFE.pas` (≈ linha 513): mesmo problema, **não alterado** (tela antiga; a correção foi feita só na `View`).
   - ✅ `System_PDV/UPrinc.pas` (≈ linha 620): já protegido.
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
