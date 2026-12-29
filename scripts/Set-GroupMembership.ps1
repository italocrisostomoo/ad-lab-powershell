<#
.SYNOPSIS
    Cria um grupo de segurança para cada departamento e adiciona a ele os usuários da OU correspondente.

.DESCRIPTION
    Para cada departamento da lista (Financeiro, RH, TI), verifica se a OU existe e garante
    que exista um grupo de segurança global chamado GRP-<Departamento> dentro dela.
    Em seguida, adiciona ao grupo todos os usuários que estão na OU do departamento.
    A lista de pessoas vem do próprio Active Directory (usuários da OU), e não de um arquivo:
    assim, contas criadas manualmente também entram no grupo certo.
    O script é idempotente: grupos que já existem não são recriados e usuários que já são
    membros não são adicionados de novo, então ele pode ser executado várias vezes.
    Se a OU de um departamento não existir, o script emite um aviso e pula o departamento.
    No final, mostra um resumo com os totais de grupos criados, grupos já existentes,
    departamentos pulados, membros adicionados e membros que já pertenciam aos grupos.
    Segue o modelo AGDLP: os grupos globais reúnem as pessoas por departamento e servem de
    base para as permissões de acesso aos recursos.

.EXAMPLE
    .\Set-GroupMembership.ps1

    Cria os grupos que ainda não existem, adiciona os usuários de cada OU ao grupo do seu
    departamento e mostra o resumo da execução.

.EXAMPLE
    Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass; .\Set-GroupMembership.ps1

    Executa o script a partir de uma pasta de rede (por exemplo, uma pasta compartilhada)
    quando a política da máquina é RemoteSigned, que bloqueia scripts remotos sem assinatura.
    O primeiro comando libera a execução apenas na janela atual do PowerShell: a liberação
    some ao fechar a janela e não altera a configuração do computador.

.NOTES
    Autor: Ítalo Crisóstomo
    Data: 29/12/2026
    Requisitos:
      - Módulo ActiveDirectory e permissão para criar grupos e alterar membros no domínio.
      - OUs dos departamentos já criadas (executar antes o New-OUStructure.ps1).
      - Usuários já criados nas OUs (por exemplo, com o New-BulkUsers.ps1).
      - A OU Desligados não recebe grupo: contas desligadas não devem ter acessos.
#>

#Requires -Modules ActiveDirectory
Set-StrictMode -Version Latest

$departamentos = @(
    "Financeiro",
    "RH",
    "TI"
)

$dominio = (Get-ADDomain).DistinguishedName

$gruposCriados = 0
$gruposJaExistentes = 0
$departamentosPulados = 0
$membrosAdicionados = 0
$membrosJaPertencentes = 0

foreach ($departamento in $departamentos) {

    $caminhoOu = "OU=$departamento,$dominio"
    $ouExistente = Get-ADOrganizationalUnit -Filter "Name -eq '$departamento'" -SearchBase $dominio -SearchScope OneLevel

    if ($null -eq $ouExistente) {
        Write-Warning "OU '$departamento' não existe. Grupo e membros serão pulados." 
        $departamentosPulados++
        continue
    }

    $nomeGrupo = "GRP-$departamento"
    $grupoExistente = Get-ADGroup -Filter "Name -eq '$nomeGrupo'" 
    if ($null -eq $grupoExistente) {
        $parametrosGrupo  = @{
            Name          = $nomeGrupo
            GroupCategory = "Security"
            GroupScope    = "Global"
            Path          = $caminhoOu
            Description   = "Grupo de segurança para o departamento $departamento"
        }
        New-ADGroup @parametrosGrupo 
        Write-Host "Grupo $nomeGrupo criado com sucesso." -ForegroundColor Green
        $gruposCriados++
    }
    else {
        Write-Host "Grupo $nomeGrupo já existe." -ForegroundColor Yellow
        $gruposJaExistentes++
    }

    $grupo = Get-ADGroup -Identity $nomeGrupo
    $pessoas = @(
        Get-ADUser -Filter * -SearchBase $caminhoOu -SearchScope OneLevel -Properties MemberOf
    )

    foreach ($pessoa in $pessoas) {
        if ($pessoa.MemberOf -contains $grupo.DistinguishedName) {
            Write-Host "Usuário $($pessoa.SamAccountName) já é membro do grupo $nomeGrupo." -ForegroundColor Yellow
            $membrosJaPertencentes++
        }
        else {
            Add-ADGroupMember -Identity $grupo -Members $pessoa
            Write-Host "Usuário $($pessoa.SamAccountName) adicionado ao grupo $nomeGrupo." -ForegroundColor Green
            $membrosAdicionados++
        }
    }
}

Write-Host "Resumo da execução:" -ForegroundColor Cyan
Write-Host "Grupos criados: $gruposCriados" -ForegroundColor Green       
Write-Host "Grupos já existentes: $gruposJaExistentes" -ForegroundColor Yellow
Write-Host "Departamentos pulados: $departamentosPulados" -ForegroundColor Yellow        
Write-Host "Membros adicionados: $membrosAdicionados" -ForegroundColor Green
Write-Host "Membros já pertencentes: $membrosJaPertencentes" -ForegroundColor Yellow
