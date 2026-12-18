inherited ViewQueryFornecedorCliente: TViewQueryFornecedorCliente
  Caption = 'Pesquisar Fornecedor / Cliente'
  ClientHeight = 430
  ClientWidth = 777
  TextHeight = 13
  inherited pnlPesquisa: TPanel
    Width = 771
    inherited GrpBxPesquisar: TGroupBox
      Width = 543
      ExplicitWidth = 539
      inherited edPesquisar: TEdit
        ExplicitWidth = 491
      end
      inherited BtnPesquisar: TcxButton
        ExplicitLeft = 502
      end
    end
  end
  inherited PnlTabela: TPanel
    Width = 777
    Height = 346
    ExplicitWidth = 773
    ExplicitHeight = 345
    inherited dbgDados: TDBGrid
      Columns = <
        item
          Expanded = False
          FieldName = 'tipo'
          Title.Caption = 'Tipo'
          Width = 100
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'id'
          Title.Caption = 'Id'
          Width = 80
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'nome'
          Title.Caption = 'Fornecedor / Cliente '
          Width = 320
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'cnpj'
          Title.Caption = 'CPF / CNPJ '
          Width = 150
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'ativo'
          Title.Alignment = taCenter
          Title.Caption = 'Ativo '
          Width = 40
          Visible = True
        end>
    end
    inherited pnlBotoes: TPanel
      ExplicitTop = 301
      ExplicitWidth = 765
      inherited btnSelecionar: TcxButton
        ExplicitLeft = 539
      end
      inherited btnFechar: TcxButton
        ExplicitLeft = 652
      end
    end
  end
end
