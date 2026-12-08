<# 

.SYNOPSIS
    Cria e verifica as OUs departamentais (TI, RH, Financeiro e Desligados) no primeiro nível do domínio.
.DESCRIPTION
    Este script cria as OUs "TI", "RH", "Financeiro" e "Desligados" no primeiro nível do domínio, caso elas não existam. 
    Se já existirem, o script apenas avisa e segue para a próxima. 
    O script é idempotente, ou seja, pode ser executado várias vezes sem causar erros ou duplicações. 
    As OUs são protegidas contra exclusão acidental. A lista de OUs a criar fica no início do script e pode ser editada.
.EXAMPLE
    .\New-OUStructure.ps1

    Cria as OUs no primeiro nível do domínio, caso elas não existam. Se já existirem, o script avisa que nada precisa ser feito. No final, o script lista todas as OUs no primeiro nível do domínio.
.EXAMPLE
    Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass; .\New-OUStructure.ps1

    Executa o script a partir de uma pasta de rede (por exemplo, uma pasta compartilhada)
    quando a política da máquina é RemoteSigned, que bloqueia scripts remotos sem assinatura.
    O primeiro comando libera a execução apenas na janela atual do PowerShell: a liberação
    some ao fechar a janela e não altera a configuração do computador.
.NOTES
    Autor: Ítalo Crisóstomo
    Data: 08/12/2026 
    Requisitos: Módulo ActiveDirectory e permissão de criação de OUs no domínio.

#>

#Requires -Modules ActiveDirectory

$dominio = (Get-ADDomain).DistinguishedName
$ous = @(
    @{Nome = "TI"; Descricao = "Departamento de Tecnologia da Informação"},
    @{Nome = "RH"; Descricao = "Departamento de Recursos Humanos"},
    @{Nome = "Financeiro"; Descricao = "Departamento Financeiro"},
    @{Nome = "Desligados"; Descricao = "Contas de colaboradores desligados da empresa"}
)

foreach ($ou in $ous) {
    
    $ouExistente = Get-ADOrganizationalUnit -Filter "Name -eq '$($ou.Nome)'" -SearchBase $dominio -SearchScope OneLevel 

    if ($null -eq $ouExistente) { 
        New-ADOrganizationalUnit -Name $ou.Nome -Description $ou.Descricao -Path $dominio -ProtectedFromAccidentalDeletion $true
        Write-Host "$($ou.Nome) criada." -ForegroundColor Green
    }
    else { 
        Write-Host "$($ou.Nome) já existe: nada a fazer." -ForegroundColor Yellow
    }
}

Write-Host "OUs no primeiro nível do domínio:" -ForegroundColor Cyan
Get-ADOrganizationalUnit -Filter * -SearchBase $dominio -SearchScope OneLevel | Select-Object Name, DistinguishedName
