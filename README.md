# Laboratório de Active Directory automatizado com PowerShell

Laboratório que recria o Active Directory de uma empresa fictícia (Contoso) e automatiza,
com scripts PowerShell, o ciclo de vida das contas: estrutura de OUs, criação de usuários,
grupos, desligamento (offboarding), permissões de pastas, relatórios e políticas de grupo (GPO).

> 🚧 **Em desenvolvimento.** Script 3 de 7 concluído. Veja o [roteiro](#roteiro).

## Ambiente do laboratório

- **Servidor:** Windows Server 2025 Standard (avaliação), com Desktop Experience
- **Domínio:** `contoso.local` (NetBIOS `CONTOSO`), com um controlador de domínio (`DC01`) e DNS integrado
- **Virtualização:** VirtualBox, com IP fixo configurado via PowerShell
- **Linguagem:** Windows PowerShell 5.1 com o módulo `ActiveDirectory`
- **Fluxo de trabalho:** scripts escritos no VS Code e versionados com Git; executados na VM
  a partir de uma pasta compartilhada (o código fica fora da VM, então restaurar um snapshot não apaga o trabalho)

### Estrutura do domínio

```
contoso.local
├── Domain Controllers
├── TI
├── RH
├── Financeiro
└── Desligados
```

## Roteiro

| # | Script | O que faz | Status |
|---|---|---|---|
| 1 | `New-OUStructure.ps1` | Cria as OUs por departamento (TI, RH, Financeiro, Desligados) | ✅ Pronto |
| 2 | `New-BulkUsers.ps1` | Cria usuários a partir de um CSV, com senha inicial e troca obrigatória no primeiro login | ✅ Pronto |
| 3 | `Set-GroupMembership.ps1` | Cria grupos por departamento e associa os usuários | ✅ Pronto |
| 4 | `Disable-Offboarding.ps1` | Desativa a conta, move para Desligados, remove dos grupos e grava log | ⏳ Planejado |
| 5 | `Set-SharePermissions.ps1` | Cria pastas por departamento com permissões NTFS via grupos | ⏳ Planejado |
| 6 | `Get-ADReport.ps1` | Gera relatório CSV: contas inativas há mais de 30 dias, desativadas e membros por grupo | ⏳ Planejado |
| 7 | GPO via script | Cria políticas (papel de parede, bloqueio de tela) e vincula às OUs | ⏳ Planejado |

## Boas práticas adotadas

- **Idempotência:** os scripts podem ser executados várias vezes sem gerar erros ou duplicar objetos
  (verificam se o objeto já existe antes de criar).
- **Nada fixo no código:** o domínio é descoberto em tempo de execução (`Get-ADDomain`), sem nomes digitados à mão.
- **Sem senhas no código nem nos arquivos de dados:** senhas são solicitadas na execução.
- **OUs protegidas contra exclusão acidental.**
- **Ajuda integrada:** cada script tem ajuda comentada, consultável com `Get-Help`.
- **Tratamento de falhas com rollback:** se a criação de um objeto falhar no meio do caminho, o script desfaz o que ficou pela metade, para não deixar contas inconsistentes no domínio.
- **Permissões via grupos (modelo AGDLP):** acessos são concedidos a grupos, nunca diretamente a pessoas; entrar ou sair de um grupo concede ou retira todos os acessos do departamento de uma vez.

## Como executar

**Pré-requisitos**

- Um controlador de domínio (ou máquina com RSAT) com o módulo `ActiveDirectory`
- Conta com permissão para criar OUs, usuários e grupos no domínio (por exemplo, Domain Admins)

**Executando os scripts**

```powershell
# Se o script estiver em uma pasta de rede e a política da máquina for RemoteSigned,
# libere a execução apenas para esta janela do PowerShell:
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass

# Na pasta raiz do repositório, nesta ordem:
.\scripts\New-OUStructure.ps1
.\scripts\New-BulkUsers.ps1
.\scripts\Set-GroupMembership.ps1

# Para ver a ajuda completa de qualquer script (troque pelo nome do script desejado):
Get-Help .\scripts\Set-GroupMembership.ps1 -Full
```

> **Observação:** o domínio `.local` é usado apenas por ser um laboratório. Em produção,
> o recomendado é um subdomínio de um domínio registrado da empresa (por exemplo, `ad.empresa.com.br`).

## Autor

**Ítalo Crisóstomo** · [LinkedIn](https://www.linkedin.com/in/italo-crisostomo) · [GitHub](https://github.com/italocrisostomoo)

## Licença

Distribuído sob a licença MIT. Veja o arquivo [LICENSE](LICENSE).
