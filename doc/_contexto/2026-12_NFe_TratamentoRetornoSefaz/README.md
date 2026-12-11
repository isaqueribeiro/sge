# Tratamento do retorno da SEFAZ na emissão de NF-e / NFC-e (ACBr)

**Início:** 10/12/2026
**Situação:** correções implementadas e compiladas em `Sys/UDMNFe.pas`, **sem commit**. Aguardando testes no cliente (11/12/2026).
**Base do código:** commit `2cf289da` (branch `master`).

Arquivos desta pasta:

| Arquivo | Conteúdo |
|---|---|
| `README.md` | Contexto, diagnóstico e o que foi alterado (este arquivo) |
| `TESTES.md` | Roteiro de testes no cliente e o que coletar em cada caso |
| `PENDENCIAS.md` | Ajustes identificados e ainda não aplicados |

---

## 1. Problema relatado

- A nota é **autorizada normalmente**, mas quando a SEFAZ devolve uma **rejeição** a mensagem correta não aparece.
- Em vez dela o usuário vê uma mensagem crua de timeout:
  `Erro Interno: 12002 / Erro HTTP: 0 / URL: https://nfe.svrs.rs.gov.br/ws/NfeStatusServico/NfeStatusServico4.asmx / Erro: 12002 - TimeOut de Requisição`

## 2. Diagnóstico

Conferido no código do sistema e no fonte do ACBr instalado em `C:\Delphi\_Components\ACBr\Fontes`.

### 2.1 Como o ACBr trata o envio síncrono

- `TACBrNFe.Enviar` limpa `WebServices.Enviar` e `WebServices.Retorno` antes de enviar.
- Em `TNFeRecepcao.TratarResposta` (síncrono):
  - `Enviar.cStat` / `Enviar.xMotivo` recebem os valores do **protNFe** (a nota), não os do lote (104).
  - `Result := (lote = 104) and CstatProcessado(cStat da nota)`, onde `CstatProcessado` aceita **100, 120 e 150**.
  - Só quando `Result = True` o ACBr preenche `NotasFiscais[0].NFe.procNFe` e `Enviar.Protocolo`.
- Em `TWebServices.Envia`, se `Enviar.Executar = False` o ACBr **gera exceção** com o `xMotivo`. Logo, `ACBrNFe.Enviar` nunca devolve `False`: devolve `True` ou gera exceção.
- `WebServices.Retorno` (consulta de recibo) **só é executado no envio assíncrono**, ou quando o síncrono volta com 103. No síncrono ele fica vazio.
- Os objetos de `WebServices` envolvidos:

| Objeto | Serviço SEFAZ | Quando é preenchido |
|---|---|---|
| `Enviar` | NFeAutorizacao | Sempre. No síncrono já traz a autorização |
| `Retorno` | NFeRetAutorizacao (recibo) | Só no assíncrono, automaticamente |
| `Recibo` | NFeRetAutorizacao (recibo) | Só quando chamado manualmente |
| `Consulta` | NFeConsultaProtocolo (chave) | Em `ACBrNFe.Consultar` |

### 2.2 Defeitos encontrados (código antigo)

1. **Rejeição quebrava o `except`.** `IfThen(aSincrono, ..., Retorno.NFeRetorno.ProtDFe.Items[0].cStat)`: o Delphi avalia os dois argumentos de `IfThen`, e `ProtDFe` está vazio no síncrono, o que gera `EListError` ("List index out of bounds (0)") **dentro do `except`**. O `Case` de rejeições, o `ShowError` e o `FMensagemErro` nunca eram alcançados.
2. **`procNFe.cStat` usado como status da rejeição.** Na rejeição ele fica 0. O status real está em `WebServices.Enviar.cStat`.
3. **Chave e protocolo vazios na autorização.** Eram lidos de `WebServices.Retorno.ChaveNFe/Protocolo/Recibo`, que não é usado no síncrono. A TBNFE recebia CHAVE e PROTOCOLO em branco (o XML com protocolo era gravado corretamente).
4. Só o **100** era aceito como autorização (faltava o 150). Para uso denegado faltavam **110** e **303**.
5. `ACBrNFe.Consultar` sem proteção logo após a autorização: um timeout ali levava uma nota **autorizada** para o `except`, sem atualizar a numeração, o que leva a rejeição de duplicidade na próxima emissão.
6. `GerarNFeACBr` / `GerarNFeEntradaACBr` / `GerarNFCeACBr` tratam as próprias exceções (apenas `ShowError`), e o envio seguia mesmo com a geração falhando.
7. Bloco de `WebServices.Recibo` no `except` nunca era executado (consulta de recibo manual não é chamada).
8. **NFC-e:** o `StatusServico` era executado com `ModeloDF = moNFe` (`LerConfiguracao` define moNFe; `GerarNFCeACBr` só troca para moNFCe depois). Ele verificava o serviço da **NF-e**. Uma exceção ali caía no `except` com `aSincrono` sem valor.
9. **NFC-e:** `VersaoDF := TpcnVersaoDF(cbVersaoDF.ItemIndex)`. O padrão do INI é 0, ou seja **ve200**.

### 2.3 Origem da mensagem de timeout

- A URL da mensagem (`NfeStatusServico4`) é do **status do serviço**, chamado em `Sys/UGeVendaGerarNFe.pas` (≈ linha 330) **antes** da emissão, sem `try/except`. Uma falha de comunicação gera exceção (não retorna `False`), e a exceção vai para o handler padrão do Delphi (`Application.OnException` está comentado em `UDMRecursos.pas:252`).
- O timeout padrão do ACBr é **5000 ms** (`ACBrDFeConfiguracoes.pas:782`) e o projeto não define `WebServices.TimeOut`.
- Hipótese a confirmar nos testes: após a rejeição, o usuário via "List index out of bounds" (item 1), a tela de geração permanecia aberta, ele clicava de novo e então o `StatusServico` expirava.

### 2.4 Evidências analisadas

| Caso | Arquivos | Retorno | O que mostrou |
|---|---|---|---|
| Nota 1660 | `1660-pro-lot.xml` | 104 / **100** | Autorizada; chave e protocolo voltariam vazios |
| Nota 648 (DISNORTE) | `648-env-lot.xml.nfe`, `648-pro-lot.xml` | 104 / **100** | Caminho de sucesso (env-lot renomeado; `pro-lot` não é renomeado) |
| Nota 649 (DISNORTE) | `649-env-lot.xml`, `649-pro-lot.xml` | 104 / **232** | Rejeição "IE do destinatário não informada"; nenhum arquivo renomeado, o que confirma a quebra no `except` |

Sobre a rejeição 232 da 649: a 648 (Fundo Municipal de Educação – Moju) foi autorizada com a **mesma estrutura** (`indIEDest=2` sem IE, `indFinal=0`, `indPres=0`). A causa provável é cadastral: o CNPJ do Município de Abaetetuba (05.105.127/0001-99) pode ter IE ativa no CCC/SINTEGRA-PA. Isso ainda precisa ser verificado.

Os XMLs estavam em `C:\Users\Isaque M. Ribeiro\Desktop\` e em `C:\Users\Isaque M. Ribeiro\AppData\Local\Temp\` (não foram copiados para o repositório por conterem dados do cliente).

---

## 3. O que foi alterado (`Sys/UDMNFe.pas`)

As versões antigas das três funções foram mantidas comentadas com `{* … *}` logo acima das novas. Não há `}` dentro desses trechos, então o código antigo está isolado.

| Função | Versão nova | Versão antiga comentada |
|---|---|---|
| `GerarNFeOnLineACBr` (saída) | linha ≈ 2197 | 1902–2195 |
| `GerarNFeEntradaOnLineACBr` (entrada) | linha ≈ 5023 | 4774–5021 |
| `GerarNFCeOnLineACBr` (NFC-e) | linha ≈ 8871 | 8620–8869 |
| `GerarNFCeACBr`: `VersaoDF := ve400` fixo | linha ≈ 9198 | — |

### 3.1 Estrutura comum às três funções

Rotinas internas (nested):

- **`NotaDenegada(cStat)`**: 110, 205, 301, 302, 303 (via `case`, pois um set do Delphi não aceita valores acima de 255).
- **`LerRetornoSefaz`**: lê o status sem acessar listas vazias.
  - Chave: `NotasFiscais[0].NumID` (existe desde a geração da nota).
  - Protocolo: `NotasFiscais[0].NFe.procNFe.nProt`, senão `Enviar.Protocolo`.
  - Status: `Retorno.NFeRetorno.ProtDFe[0]` se houver itens (assíncrono / fallback 103); senão `Enviar.cStat/xMotivo`.
- **`ConsultarSituacaoNaSefaz`**: `ACBrNFe.Consultar` protegido. Só altera o status se a nota estiver autorizada ou denegada (`WebServices.Consulta.cStat/XMotivo/Protocolo`).
- **`RegistrarNota`**: numeração, lote, XML com protocolo e renomeação dos logs.
  - Saída: `UpdateNumeroNFe`, `UpdateLoteNFe`, `GuardarLoteNFeVenda`.
  - Entrada: `UpdateNumeroNFe`, `UpdateLoteNFe`, `GuardarLoteNFeEntrada`.
  - NFC-e: apenas `UpdateNumeroNFCe` (como antes; lote calculado por `ddhhmmss`, sem `UpdateLoteNFe`).

Fluxo:

1. Inicializa todas as variáveis e parâmetros `var` antes do `try`.
2. Gera a nota. Se `FileNameXML` vier vazio ou `NotasFiscais.Count = 0`, sai com `FMensagemErro` (a rotina de geração já exibiu o erro).
3. `aEnvioIniciado := True` e `ACBrNFe.Enviar(lote, False, True)`. A impressão é feita só depois do registro.
4. `LerRetornoSefaz`. Se `not CstatProcessado`, gera exceção.
5. `Consultar` complementar, protegido.
6. `RegistrarNota`, `Result := True` e impressão protegida (`ShowWarning` se falhar).
7. No `except`:
   - `if aEnvioIniciado then LerRetornoSefaz`. **Guarda adicionada em 10/12:** antes do envio, `WebServices.Enviar` pode conter o cStat 100 da emissão anterior, o que registraria uma nota não enviada.
   - Se status 0 (sem resposta) ou 204 (duplicidade), `ConsultarSituacaoNaSefaz`.
   - Se autorizada, `RegistrarNota` e `True`.
   - Se denegada, atualiza a numeração; com `GetPermititNFeDenegada`, retorna `True` com `Denegada`; senão remove o lote e pede nova geração.
   - Senão, o `Case` de rejeições existente (mensagens de IE, CFOP etc.).

### 3.2 Particularidades

- **Entrada:** antes, a nota denegada nunca retornava `True` (removia o lote e pedia nova geração). Agora segue `GetPermititNFeDenegada`, como a saída. Os chamadores (`UGeEntradaEstoqueGerarNFe.pas`, `View/View.Entrada.GerarNFE.pas`) já tratam `aDenegada`. **Mudança de comportamento a validar.**
- **NFC-e:**
  - Nova rotina `ServicoNFCeDisponivel`: define `ModeloDF := moNFCe` antes do `StatusServico` e não gera exceção (`DelphiIsRunning` retorna `True`).
  - Executada fora do `try` principal. Se indisponível, `ShowWarning(FMensagemErro)` e `Exit`. Antes a função saía em silêncio quando o status retornava `False`.
  - `LerConfiguracao` ficou fora do `try` (usa só `try/finally`; um erro ali sobe para o PDV).
  - Motivo de denegação mantém o prefixo `'NFC-e denegada por '`.

### 3.3 Situação da compilação

- Compilado com sucesso em 10/12/2026.
- **Sem commit.** Alterações apenas em `Sys/UDMNFe.pas`.

## 4. Envio pendente sem recibo (11/12/2026)

**Problema.** As telas e as consultas de pendência usavam `LOTE_NFE_RECIBO` para saber se a NF-e foi enviada ou está pendente. No envio síncrono a SEFAZ não devolve recibo, então a guia "Informações de Envio NF-e" sumiu, "Limpar LOG" nunca habilitava e um envio sem resposta não ficava pendente. Pior: a nova tentativa gerava outro `cNF` (outra chave) com o mesmo número, e se a primeira tivesse sido autorizada a SEFAZ rejeitaria (539).

**Solução aplicada (compilada em 11/12/2026):**

| Onde | O que mudou |
|---|---|
| `UDMNFe.pas`: `GuardarLoteNFeVenda` / `GuardarLoteNFeEntrada` | Novo parâmetro opcional `Chave`, gravado em `VERIFICADOR_NFE`. Com lote 0, a chave é limpa se a venda/compra ainda não tem nota (`NFE` / `NF`) |
| `UDMNFe.pas`: `GerarNFeOnLineACBr` / `GerarNFeEntradaOnLineACBr` | Lote e chave (`NotasFiscais[0].NumID`) gravados **antes** do `Enviar`. No `except`: rejeição (cStat ≥ 200, exceto 204) ou nota não recebida (consulta da chave = 217) retiram lote e chave; sem resposta, ficam e a mensagem avisa que o envio está pendente |
| `UDMNFe.pas`: novas funções | `EnvioNFeIniciado(lote, nota)` = lote > 0 ou nota > 0. `EnvioNFePendente(lote, nota)` = lote > 0 e nota = 0. `VerificarEnvioPendenteNFe(empresa, chave, ...)` consulta a chave na SEFAZ e devolve `TResultadoEnvioPendente` |
| `UDMNFe.pas`: `VerificarEnvioPendenteNFe` | Localiza `<chave>-nfe.xml` (em `PathNFe` e subpastas) e consulta. Autorizada ou denegada: grava o XML com protocolo e avança o contador `NFE_NUMERO` (só se for maior). 217: `repNaoRecebida`. Sem resposta, XML não localizado ou outro cStat: `repIndefinido` |
| `UDMNFe.dfm`: `fdQryEmissaoNFePendente` e `SGE.Controller.XML_NFeEnviada.ListaNFePendente` | Sem `lote_nfe_recibo is not null`; nova coluna `Chave`. O aviso de `EmissaoNFE_Pendente` mostra o recibo, ou a chave quando não houver recibo |
| `UGeVenda.pas` e `View/View.Entrada.pas` | Guia e "Limpar LOG" pelos critérios acima. Ao gerar a NF-e: com recibo, `BuscarRetornoReciboNFe` (como antes); sem recibo e pendente, `VerificarEnvioPendenteNFe`: autorizada/denegada → registra em `TBNFE_ENVIADA` como no fluxo do recibo (lote = `LOTE_NFE_NUMERO`, recibo vazio); não recebida → limpa a pendência e gera normalmente; indefinido → aviso e sai. Documento referenciado (devolução) só é pedido sem envio pendente. "Copiar recibo" mostra a chave quando não há recibo. "Limpar LOG" também limpa `VERIFICADOR_NFE` |
| `UGeVenda.pas`: cancelamento | Bloqueio por envio pendente pelo lote; mensagem orienta a gerar a NF-e novamente para verificar pela chave |
| `SGE.Controller.Entrada.LimparLoteEmissaoNFe` | Também limpa `VERIFICADOR_NFE` quando a compra não tem nota |

**Codificação:** `UDMNFe.pas` segue UTF-8 com BOM e CRLF; os demais `.pas` foram gravados em cp1252 com CRLF; `UDMNFe.dfm` em ASCII com CRLF.

**Conferido na cópia local do J.R. Comércio (só leitura):** a consulta de pendência sem a condição do recibo não traz nenhuma venda ou compra nova; `VERIFICADOR_NFE` tem 250 caracteres nas duas tabelas.
