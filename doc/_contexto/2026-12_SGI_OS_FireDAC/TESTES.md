# Testes: tela de OS no SGI (FireDAC/MVC)

## 0. Antes de compilar

1. Na IDE, feche **sem salvar** as abas de `UGeOS`, `UGeOSFormaPagto`, `UGeOSCancelar`, `UGeOSConfirmaTitulos`, `UGeEquipamento`, `UPrinc` (SGI), `SGI.dpr`, das factories/interfaces de Model e Controller e de qualquer unit alterada que esteja aberta. Assim a IDE não grava por cima a versão que está em memória.
2. Reabra o grupo/projeto SGI e confira que `View.OS`, `SGE.Controller.OS` e `SGE.Model.DAO.OS` aparecem no Project Manager e que `UGeOS` não aparece.
3. Faça **Build** do SGI (Win32). Depois faça Build do SGE e do PDV, para confirmar que o `{$IFDEF SGI}` nas factories não quebrou esses projetos.
4. Abra `View.OS.dfm` no designer. Se a IDE perguntar sobre componentes ou eventos inexistentes, anote a mensagem e **não** aceite remover nada antes de avaliar.

## 1. Roteiro no SGI

| # | Cenário | Esperado | Resultado |
|---|---|---|---|
| 1 | Abrir Movimentação → Ordens de Serviços | Tela abre sem "Database not assigned"; a lista traz as OS do período |OK em 11/12/2026 (após a correção do access violation) |
| 2 | Filtrar por texto, por número e por situação (`RdgStatusOS`) | Lista filtrada; coluna Situação com o texto do status | |
| 3 | Selecionar uma OS e ir para a guia de cadastro | Equipamentos, serviços, produtos, técnicos, formas de pagamento, títulos e eventos carregam; nº da linha em EQUIPAMENTO/SEQ; "X" em devolvido | |
| 4 | Incluir OS: cliente, relato, um equipamento, um serviço, um produto e a forma de pagamento; salvar | Grava TBOS e detalhes; nº de controle do `GEN_OS_AAAA`; total da forma de pagamento = total líquido |Parcial em 11/12/2026: OS gravada com cliente, relato, um serviço e forma de pagamento (DINHEIRO/A VISTA, total 50,00). Falta testar equipamento e produto |
| 5 | Cancelar uma inclusão | Volta para a lista; os detalhes mostrados são os da OS corrente | |
| 6 | Alterar a OS: mudar quantidade/desconto, excluir um serviço; salvar | Totais corretos; o serviço excluído não volta ao reabrir | |
| 7 | Forma de pagamento: trocar forma/condição (tela `UGeOSFormaPagto`) | A grade mostra a descrição da forma e da condição logo após confirmar | |
| 8 | Fluxo de status: Finalizar edição → Iniciar avaliação → Lançar parecer → Aprovar (serviços/produtos) → Atendimento → Finalizar | Cada passo grava o status e um evento automático | |
| 9 | Técnicos: inserir técnico e atualizar comissão | Grava TBOS_TECNICO com o valor calculado | |
| 10 | Eventos: inserir/editar evento manual | Grava TBOS_EVENTO com o sequencial seguinte | |
| 11 | Imprimir orçamento e imprimir OS | Relatórios com emitente, tomador, serviços e produtos | |
| 12 | Faturar a OS (caixa aberto), com cupom não fiscal automático | Títulos gerados e confirmados (ver também o cenário 20); pagamento registrado; cupom impresso; status Faturada | |
| 13 | Gerar/imprimir boletos (estação que emite boleto) | `BoletosGerados`/`FormaPagtoEmitiBoleto` respondem; boletos gerados | |
| 14 | Corrigir endereço de entrega (OS finalizada/faturada) | DADOS_ENTREGA gravado e a OS recarregada | |
| 15 | Cancelar OS sem títulos baixados | Cancelada; evento gravado; a lista reabre posicionada na OS | |
| 16 | Tentar cancelar OS com título baixado | Aviso de título(s) já baixado(s); nada é cancelado | |
| 17 | Excluir OS em edição | Excluída; tentar excluir OS em avaliação ou depois mostra o aviso | |
| 18 | Cancelar OS (tela `UGeOSCancelar`): conferir os dados mostrados (número, tomador, NFS) e o motivo com menos de 15 caracteres | Tela abre sem "Database not assigned"; aviso do motivo; com motivo válido, TBOS fica com STATUS cancelada, CANCEL_DATAHORA/USUARIO/MOTIVO preenchidos | |
| 19 | Equipamentos (`UGeEquipamento`): pelo botão do equipamento na OS, incluir, alterar, filtrar por descrição/CPF-CNPJ e selecionar um equipamento | Código do `GEN_CLIENTE_EQUIPAMENTO_ID`; legenda Placa/Serial conforme o tipo; o equipamento selecionado preenche a linha da OS | |
| 20 | Faturar a prazo (tela `UGeOSConfirmaTitulos`): alterar vencimento, forma e valor de uma parcela e confirmar | Tela abre sem "Type mismatch"; dia da semana e totais corretos; TBCONTREC atualizada | |

Os itens 11 e 12 também cobrem o teste do G4 (`DMNFSe` sob demanda) que estava pendente em `doc/_contexto/2026-12_TelaLogin/`.
