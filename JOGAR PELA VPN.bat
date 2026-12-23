@echo off
setlocal EnableExtensions
title Gravidade Suspeita - Jogar pela VPN
set "PORTA=24870"
set "EU=%~f0"
set "RADMIN=%ProgramFiles(x86)%\Radmin VPN\RvRvpnGui.exe"
set "JOGO=%LOCALAPPDATA%\Programs\Gravidade Suspeita\Gravidade Suspeita.exe"
if exist "%~dp0Gravidade Suspeita.exe" set "JOGO=%~dp0Gravidade Suspeita.exe"
if /i "%~1"=="LIBERAR" goto liberar

:menu
cls
echo ==============================================================
echo    GRAVIDADE SUSPEITA - JOGAR COM AMIGOS DE OUTRAS CASAS
echo ==============================================================
echo.
echo  A VPN faz os computadores acharem que estao na mesma casa.
echo  Todos precisam abrir este arquivo, cada um no seu PC.
echo.
echo    1 - Eu vou CRIAR a sala
echo    2 - Eu vou ENTRAR na sala de um amigo
echo    3 - Sair
echo.
set "OP="
set /p "OP=Digite 1, 2 ou 3 e aperte Enter: "
if "%OP%"=="1" goto instalar
if "%OP%"=="2" goto instalar
if "%OP%"=="3" exit /b 0
goto menu

:instalar
if exist "%RADMIN%" goto pronto
cls
echo  O programa de VPN (Radmin VPN, gratis) ainda nao esta instalado.
echo.
set "OK="
set /p "OK=Instalar agora? Digite S para sim ou N para nao: "
if /i not "%OK%"=="S" goto menu
where winget >nul 2>nul
if errorlevel 1 goto site
echo.
echo  Se aparecer uma pergunta sobre os termos, leia e responda Y para aceitar.
echo  O Windows tambem pode pedir permissao: clique em Sim.
echo.
winget install -e --id Famatech.RadminVPN
if exist "%RADMIN%" goto pronto
:site
echo.
echo  Vou abrir o site oficial. Clique em "Free Download", instale e volte aqui.
start "" "https://www.radmin-vpn.com/"
pause
if exist "%RADMIN%" goto pronto
echo.
echo  Ainda nao encontrei o Radmin VPN instalado neste computador.
pause
goto menu

:pronto
start "" "%RADMIN%"
if "%OP%"=="2" goto amigo

cls
echo  Liberando a sala no Firewall do Windows (so para a VPN e a sua casa).
echo  Quando o Windows perguntar, clique em Sim.
powershell -NoProfile -Command "try { Start-Process -FilePath $env:ComSpec -ArgumentList ('/c \"\"' + $env:EU + '\" LIBERAR\"') -Verb RunAs -Wait } catch { exit 1 }"
netsh advfirewall firewall show rule name="Gravidade Suspeita VPN" >nul 2>nul
if errorlevel 1 (echo  Aviso: a liberacao nao foi feita. Se seus amigos nao entrarem, abra de novo e clique em Sim.) else (echo  Pronto, liberado.)
echo.
echo  AGORA, na janela do Radmin VPN:
echo    1. Aperte o botao de ligar, se estiver desligado.
echo    2. Clique em Rede e depois em Criar rede.
echo    3. Invente um nome e uma senha. Nao use uma senha sua de verdade.
echo    4. Mande o nome e a senha para os seus amigos.
goto esperar

:amigo
cls
echo  AGORA, na janela do Radmin VPN:
echo    1. Aperte o botao de ligar, se estiver desligado.
echo    2. Clique em Rede e depois em Entrar em uma rede existente.
echo    3. Digite o nome e a senha que o seu amigo mandou.

:esperar
echo.
echo  Quando terminar, volte aqui.
pause
set "IPVPN="
for /f "tokens=2 delims=:" %%a in ('ipconfig ^| findstr /C:"IPv4" ^| findstr /R /C:": 26\.[0-9]"') do set "IPVPN=%%a"
echo.
if defined IPVPN goto ligada
echo  A VPN ainda nao esta ligada. Aperte o botao de ligar no Radmin VPN.
goto esperar

:ligada
echo  VPN LIGADA! Seu endereco nela:%IPVPN%
echo.
if "%OP%"=="1" echo  No jogo: CRIAR PARTIDA, copie o codigo e mande para os amigos.
if "%OP%"=="2" echo  No jogo: ENTRAR NA SALA e cole o codigo que o seu amigo mandou.
echo.
if not exist "%JOGO%" goto semjogo
echo  Vou abrir o jogo.
pause
start "" "%JOGO%"
exit /b 0
:semjogo
echo  Agora abra o jogo.
pause
exit /b 0

:liberar
netsh advfirewall firewall delete rule name="Gravidade Suspeita VPN" >nul 2>nul
netsh advfirewall firewall add rule name="Gravidade Suspeita VPN" dir=in action=allow protocol=UDP localport=%PORTA% remoteip=26.0.0.0/8,LocalSubnet profile=any
exit /b %errorlevel%
