<#
.SYNOPSIS
    Cria usuários no Active Directory a partir de um arquivo CSV, cada um na OU do seu departamento.

.DESCRIPTION
    Lê o arquivo data\usuarios.csv (localizado a partir da pasta do script) e cria uma conta
    para cada funcionário na OU correspondente ao seu departamento (ex.: OU=TI).
    A senha inicial é solicitada na execução (não fica no código nem no CSV) e vale para
    todos os novos usuários; a troca de senha no primeiro login é obrigatória.
    O script é idempotente: usuários que já existem no domínio são ignorados, então ele pode
    ser executado várias vezes sem duplicar contas.
    Se a OU do departamento não existir, o script emite um aviso, pula o funcionário e segue
    para o próximo. Se a criação de um usuário falhar (por exemplo, senha fora da política do domínio), o script
    avisa o motivo, remove a conta criada pela metade (rollback) e segue para o próximo.
    No final, mostra um resumo com os totais de lidos, já existentes, pulados, criados e falhas.

.EXAMPLE
    .\New-BulkUsers.ps1

    Pede a senha inicial, cria os usuários que ainda não existem e mostra o resumo da execução.

.EXAMPLE
    Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass; .\New-BulkUsers.ps1

    Executa o script a partir de uma pasta de rede (por exemplo, uma pasta compartilhada)
    quando a política da máquina é RemoteSigned, que bloqueia scripts remotos sem assinatura.
    O primeiro comando libera a execução apenas na janela atual do PowerShell: a liberação
    some ao fechar a janela e não altera a configuração do computador.

.NOTES
    Autor: Ítalo Crisóstomo
    Data: 11/12/2026
    Requisitos:
      - Módulo ActiveDirectory e permissão para criar usuários no domínio.
      - OUs dos departamentos já criadas (executar antes o New-OUStructure.ps1).
      - CSV com as colunas: Nome,Sobrenome,Login,Departamento,Cargo.
      - A senha inicial deve respeitar a política de senhas do domínio.
#>

#Requires -Modules ActiveDirectory
Set-StrictMode -Version Latest

$caminhoCsv = Join-Path -Path $PSScriptRoot -ChildPath "..\data\usuarios.csv"
$usuarios   = @(Import-Csv -Path $caminhoCsv -Encoding UTF8)

$dominio = (Get-ADDomain).DistinguishedName
$dominioDns = (Get-ADDomain).DnsRoot

$senha = Read-Host -Prompt "Senha inicial para os novos usuários" -AsSecureString

$jaExistiam = 0
$pulados = 0
$criados = 0
$falhas = 0

foreach ($usuario in $usuarios) {

    $caminhoOu = "OU=$($usuario.Departamento),$dominio"
    $ouExistente = Get-ADOrganizationalUnit -Filter "Name -eq '$($usuario.Departamento)'" -SearchBase $dominio -SearchScope OneLevel
    if ($null -eq $ouExistente) {
        Write-Warning "OU '$($usuario.Departamento)' não existe. Usuário $($usuario.Login) será pulado." 
        $pulados++
        continue
    }

    $usuarioExistente = Get-ADUser -Filter "SamAccountName -eq '$($usuario.Login)'" 

    if ($null -ne $usuarioExistente) {
        Write-Host "Usuário $($usuario.Login) já existe." -ForegroundColor Yellow
        $jaExistiam++
        continue
    }

    $parametrosUsuario = @{
        Name                  = "$($usuario.Nome) $($usuario.Sobrenome)"
        GivenName             = $usuario.Nome
        Surname               = $usuario.Sobrenome
        DisplayName           = "$($usuario.Nome) $($usuario.Sobrenome)"
        SamAccountName        = $usuario.Login
        UserPrincipalName     = "$($usuario.Login)@$dominioDns"
        Path                  = $caminhoOu
        Department            = $usuario.Departamento
        Title                 = $usuario.Cargo
        AccountPassword       = $senha
        ChangePasswordAtLogon = $true
        Enabled               = $true
    }

    try {
        New-ADUser @parametrosUsuario -ErrorAction Stop
        Write-Host "Usuário $($usuario.Login) criado com sucesso." -ForegroundColor Green
        $criados++
    }
    catch {
        Write-Warning "Falha ao criar usuário $($usuario.Login): $($_.Exception.Message)" 
        $falhas++

        $contaParcial = Get-ADUser -Filter "SamAccountName -eq '$($usuario.Login)'"
        if ($null -ne $contaParcial) {
            Remove-ADUser -Identity $contaParcial -Confirm:$false
            Write-Warning "Removida conta parcialmente criada: $($usuario.Login)"
        }
    }
}

Write-Host "Resumo da execução: " -ForegroundColor Cyan
Write-Host "Usuários lidos do CSV: $($usuarios.Count)" -ForegroundColor Cyan
Write-Host "Usuários já existentes: $jaExistiam" -ForegroundColor Yellow
Write-Host "Usuários pulados (OU não existente): $pulados" -ForegroundColor Yellow
Write-Host "Usuários criados com sucesso: $criados" -ForegroundColor Green
Write-Host "Falhas ao criar usuários: $falhas" -ForegroundColor Red
