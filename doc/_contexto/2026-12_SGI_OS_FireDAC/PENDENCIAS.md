# Pendências: tela de OS no SGI (FireDAC/MVC)

## Situação em 11/12/2026

- [x] Fase 1 (Model/Controller) e fase 2 (`View.OS`) escritas.
- [x] Commitado em andamento em 11/12/2026, a pedido do usuário (ainda sem a recompilação da correção do access violation).
- [x] Fase 3 (telas auxiliares) escrita em 11/12/2026. **Não compilada**; incluída no mesmo commit.
- [ ] Compilar SGI, SGE e PDV e executar o roteiro de `TESTES.md`.
- [x] Primeiro teste (11/12/2026): o SGI compilou; ao abrir a tela deu access violation no `FormCreate` (ver seção 5 do `README.md`). Corrigido, falta recompilar e retestar o cenário 1.
- [x] Segundo teste (11/12/2026): a tela abriu, mas a OS nova não gravava ("* LEGENDA") e não deixava inserir serviço (ver seção 5 do `README.md`). Corrigido e confirmado em 11/12/2026: a OS foi gravada com serviço.

## Fase 3: telas auxiliares (migradas, falta compilar e testar)

Estas telas são chamadas pela OS e usavam componentes IBX sem conexão ("Database not assigned"). Foram migradas para FireDAC diretamente na própria unit (sem DAO/Controller), por serem pequenas:

- [x] **1. `Sys/UGeOSConfirmaTitulos`**: `qryTitulos` e `updParcela` viraram `TFDQuery`. O `cdsTitulos` (TClientDataSet via provider) e seus campos persistentes não mudaram. Testar no cenário 12 (faturar a prazo).
- [x] **2. `Sys/UGeOSCancelar`**: `cdsOS` virou `TFDQuery` só de consulta, sem campos persistentes; o cancelamento é gravado com `UPDATE` direto em TBOS. Testar nos cenários 15 e 18.
- [x] **3. `Sys/UGeEquipamento`**: passou a usar o `fdQryTabela`/`fdUpdTabela` da `TfrmGrPadraoCadastro` (como `UGeBairro`). Testar nos cenários 4 e 19.

Pontos de atenção na compilação/abertura:

- `UGeOSConfirmaTitulos`: o `qryTitulos` tem `MapRules` FmtBCD → BCD e AnsiString → WideString para casar com os tipos dos campos do `cdsTitulos`. Se ainda aparecer "Type mismatch for field …" ao abrir, anotar o campo e os tipos da mensagem.
- `UGeEquipamento`: campos persistentes do `fdQryTabela` com os mesmos tipos do IBX (`TIBStringField` → `TStringField`). Se aparecer "Type mismatch", anotar a mensagem.

## Observações

- `TfrmGeOSFormaPagto.GetValorTotalOS` (propriedade `ValorTotalOS`) usa a variável global `ViewOS`, que o `FormFunction.ShowModalForm` não atribui. Hoje ninguém chama essa propriedade, e o problema já existia com `frmGeOS`.
- Em FireDAC, campos `TIMESTAMP` vêm como `TSQLTimeStampField`. O `TTabelaController` não aplica `DisplayFormat` nesse tipo, então `DATA_CADASTRO` aparece no formato padrão do Windows. É só visual.
- Com o `Legenda` agora vindo do SELECT, a cor da legenda na lista só muda depois de reabrir a consulta (antes era um campo calculado). Na prática, as ações de status reabrem ou recarregam o registro.
- Outras telas de `Sys/` e `System_SGI/` ainda têm componentes IBX (≈ 164 referências a `ibdtbsBusiness`/`ibtrnsctnBusiness` nos DFMs). Vale fazer um levantamento separado.
