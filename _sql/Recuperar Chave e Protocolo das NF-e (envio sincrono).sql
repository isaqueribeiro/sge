/*
  Recuperar CHAVE e PROTOCOLO das NF-e de saida gravadas sem esses dados.

  Contexto:
    Desde a versao com envio sincrono da NF-e (commit 339149a4, 15/10/2025), a rotina
    TDMNFe.GerarNFeOnLineACBr deixou de devolver chave e protocolo para a tela de venda.
    As notas foram autorizadas e o XML autorizado (com protNFe) foi gravado em
    TBNFE_ENVIADA.XML_FILE, mas os campos CHAVE e PROTOCOLO ficaram vazios, assim como
    TBVENDAS.VERIFICADOR_NFE. Sem a chave, o cancelamento e a carta de correcao dessas
    notas nao funcionam.
    Detalhes: doc/_contexto/2026-12_NFe_TratamentoRetornoSefaz/PENDENCIAS.md (item 2.1).

  O script:
    - so altera notas com PROTOCOLO vazio cujo XML contem a chave (Id="NFe...") e o
      protocolo (<nProt>);
    - corrige todas as empresas da base;
    - e idempotente: pode ser executado de novo sem efeito sobre o que ja foi corrigido;
    - nao altera numeracao, lotes, status nem XML.

  Como executar:
    1. FACA BACKUP DA BASE (gbak) antes e execute fora do horario de uso.
    2. Execute os blocos na ordem (isql ou IBExpert), conferindo os SELECTs de diagnostico.
    3. Se os numeros conferirem, execute o COMMIT ao final. Caso contrario, ROLLBACK.

  Validado em 11/12/2026 numa copia da base do cliente J.R. Comercio (4 empresas):
  697 notas corrigidas, 0 divergencias em relacao ao XML; restaram 4 notas de 2024 sem
  protNFe no XML (fora do escopo, verificar individualmente). Execucao em ~2 s.
*/

/* ===== 1. Diagnostico (antes) ===== */

select
    n.EMPRESA
  , count(*) as NOTAS_A_CORRIGIR
  , min(n.DATAEMISSAO) as PRIMEIRA
  , max(n.DATAEMISSAO) as ULTIMA
from TBNFE_ENVIADA n
where n.MODELO = 0
  and coalesce(trim(n.PROTOCOLO), '') = ''
  and position('Id="NFe' in n.XML_FILE) > 0
  and position('<nProt>' in n.XML_FILE) > 0
group by n.EMPRESA;

select
    count(*) as NOTAS_A_CORRIGIR
  , min(n.DATAEMISSAO) as PRIMEIRA
  , max(n.DATAEMISSAO) as ULTIMA
  , sum(iif(substring(n.XML_FILE from position('Id="NFe' in n.XML_FILE) + 7 for 44) similar to '[0-9]{44}', 1, 0)) as CHAVE_VALIDA
  , sum(iif(substring(n.XML_FILE from position('<nProt>' in n.XML_FILE) + 7 for 15) similar to '[0-9]{15}', 1, 0)) as PROTOCOLO_VALIDO
from TBNFE_ENVIADA n
where n.MODELO = 0
  and coalesce(trim(n.PROTOCOLO), '') = ''
  and position('Id="NFe' in n.XML_FILE) > 0
  and position('<nProt>' in n.XML_FILE) > 0;

/* NOTAS_A_CORRIGIR, CHAVE_VALIDA e PROTOCOLO_VALIDO devem ser iguais. */

/*
  Efeitos colaterais do UPDATE em TBVENDAS (passo 3): os triggers BEFORE UPDATE
  TG_VENDAS_CAIXA, TG_VENDAS_CFOP e TG_VENDAS_INDEXVALOR recalculam campos em qualquer
  atualizacao, e TG_VENDAS_ATUALIZA_CONTRATO recalcula o consumo do contrato.
  Os triggers de estoque/cancelamento so agem quando STATUS muda (o script nao muda).
  Todas as colunas abaixo devem ser 0; se alguma nao for, avaliar antes de prosseguir.
*/

select
    count(*) as VENDAS_ALVO
  , sum(iif(v.CAIXA_NUM is not null and not exists(
        select 1 from TBCAIXA c where c.ANO = v.CAIXA_ANO and c.NUMERO = v.CAIXA_NUM), 1, 0)) as PERDERIA_CAIXA
  , sum(iif(coalesce(v.CFOP_ALTERA_ESTOQUE, -1)  <> coalesce(f.CFOP_ALTERA_ESTOQUE_PRODUTO, 1)
         or coalesce(v.CFOP_GERA_TITULO, -1)     <> coalesce(f.CFOP_GERAR_TITULO, 1)
         or coalesce(v.CFOP_FATURAR_REMESSA, -1) <> coalesce(f.CFOP_FATURAR_REMESSA, 0), 1, 0)) as MUDARIA_FLAGS_CFOP
  , sum(iif(coalesce(v.INDEX_VALOR, -1) <> cast((v.TOTALVENDA * 100) as bigint), 1, 0)) as MUDARIA_INDEX_VALOR
  , sum(iif(v.STATUS > 2 and coalesce(v.CONTRATO, 0) <> 0, 1, 0)) as COM_CONTRATO
from TBVENDAS v
  left join TBCFOP f on (f.CFOP_COD = coalesce(v.CFOP, 0))
where coalesce(trim(v.VERIFICADOR_NFE), '') = ''
  and exists (
    select 1
    from TBNFE_ENVIADA n
    where n.EMPRESA  = v.CODEMP
      and n.ANOVENDA = v.ANO
      and n.NUMVENDA = v.CODCONTROL
      and n.MODELO   = 0
      and coalesce(trim(n.PROTOCOLO), '') = ''
      and position('<nProt>' in n.XML_FILE) > 0);

/* ===== 2. TBNFE_ENVIADA: CHAVE e PROTOCOLO a partir do XML autorizado ===== */

update TBNFE_ENVIADA n set
    n.CHAVE     = substring(n.XML_FILE from position('Id="NFe' in n.XML_FILE) + 7 for 44)
  , n.PROTOCOLO = substring(n.XML_FILE from position('<nProt>' in n.XML_FILE) + 7 for 15)
where n.MODELO = 0
  and coalesce(trim(n.PROTOCOLO), '') = ''
  and position('Id="NFe' in n.XML_FILE) > 0
  and position('<nProt>' in n.XML_FILE) > 0
  and substring(n.XML_FILE from position('Id="NFe' in n.XML_FILE) + 7 for 44) similar to '[0-9]{44}'
  and substring(n.XML_FILE from position('<nProt>' in n.XML_FILE) + 7 for 15) similar to '[0-9]{15}';

/* ===== 3. TBVENDAS: VERIFICADOR_NFE com a chave da NF-e ===== */

update TBVENDAS v set
  v.VERIFICADOR_NFE = (
    select max(n.CHAVE)
    from TBNFE_ENVIADA n
    where n.EMPRESA  = v.CODEMP
      and n.ANOVENDA = v.ANO
      and n.NUMVENDA = v.CODCONTROL
      and n.MODELO   = 0
      and coalesce(trim(n.CHAVE), '') <> '')
where coalesce(trim(v.VERIFICADOR_NFE), '') = ''
  and exists (
    select 1
    from TBNFE_ENVIADA n
    where n.EMPRESA  = v.CODEMP
      and n.ANOVENDA = v.ANO
      and n.NUMVENDA = v.CODCONTROL
      and n.MODELO   = 0
      and coalesce(trim(n.CHAVE), '') <> '');

/* ===== 4. Conferencia (depois) ===== */

select
    count(*) as NFE_SEM_CHAVE_OU_PROTOCOLO
from TBNFE_ENVIADA n
where n.MODELO = 0
  and (coalesce(trim(n.CHAVE), '') = '' or coalesce(trim(n.PROTOCOLO), '') = '');

/* Deve ser 0, ou apenas notas antigas cujo XML nao tem protNFe (verificar individualmente). */

select
    count(*) as VENDAS_NFE_SEM_VERIFICADOR
from TBVENDAS v
where coalesce(trim(v.VERIFICADOR_NFE), '') = ''
  and exists (
    select 1
    from TBNFE_ENVIADA n
    where n.EMPRESA  = v.CODEMP
      and n.ANOVENDA = v.ANO
      and n.NUMVENDA = v.CODCONTROL
      and n.MODELO   = 0);

/* Deve ser 0. */

/* ===== 5. Confirmar ===== */

commit;
