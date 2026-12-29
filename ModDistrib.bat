@echo off
set "CURRENT_VER=0.9.6"
for /f "delims=" %%i in ('powershell -NoProfile -Command "(Invoke-RestMethod -Uri 'https://api.github.com/repos/jekovcar/ModDistrib/releases/latest').tag_name" 2^>nul') do (
    set "LATEST_RELEASE=%%i")
if "%LATEST_RELEASE%"=="" set "LATEST_RELEASE=OFFLINE"
if not "%LATEST_RELEASE%"=="OFFLINE" (
    powershell -NoProfile -Command "$curr = [version]('%CURRENT_VER%' -replace '[^0-9.]'); $latest = [version]('%LATEST_RELEASE%' -replace '[^0-9.]'); if ($curr -lt $latest) { exit 0 } else { exit 1 }" >nul 2>&1
    if not errorlevel 1 set "warn=! ! !")
::---GotAdmin----------------------------------
REM  --> Check for permissions
>nul 2>&1 "%SYSTEMROOT%\system32\cacls.exe" "%SYSTEMROOT%\system32\config\system"

REM --> If error flag set, we do not have admin.
if '%errorlevel%' NEQ '0' (
    echo Requesting administrative privileges...
    goto UACPrompt
) else ( goto gotAdmin )

:UACPrompt
    echo Set UAC = CreateObject^("Shell.Application"^) > "%temp%\getadmin.vbs"
    set params = %*:"="
    echo UAC.ShellExecute "cmd.exe", "/c %~s0 %params%", "", "runas", 1 >> "%temp%\getadmin.vbs"

    "%temp%\getadmin.vbs"
    del "%temp%\getadmin.vbs"
    exit /B

:gotAdmin
    pushd "%CD%"
    CD /D "%~dp0"
::--------------------------------------
title  Core_distribution_modifier v%CURRENT_VER% ^| GitHub: %LATEST_RELEASE% %warn%
@echo off
:code
powershell Write-Host "ModDistrib-extract '('w/o import')'/replace kernel32.dll',' WimVers.reg in Win10/11 ISO',' unpack" -Foregroundcolor yellow -BackgroundColor darkBlue
:mount
for /f "tokens=2,*" %%a in ('reg query "HKLM\SOFTWARE\Microsoft\WimMount\Mounted Images" /s /v "Mount Path" 2^>nul ^| find "Mount Path"') do @if not exist "%%b" set "mountDir=%%b" & call set "mountDir=%%mountDir:REG_SZ    =%%"
if defined mountDir (
    Powershell Get-WindowsImage -Mounted
    powershell write-host -fore cyan "To Unmount ImagePath in Path" -NoNewline & echo  : %mountDir%
    pause
    powershell Write-Host "While unmounting and clean points',' be patient..." -Foregroundcolor darkgray
    dism /unmount-wim /mountdir:"%mountDir%" /discard
    If exist "%mountDir%" RMDIR /S /Q "%mountDir%"
    set mountDir=
    dism /Cleanup-Mountpoints > nul
    cls
goto code
)
powershell write-host -fore darkyellow "IF NOT select ISO', 'Enter path of unpacked distrib', 'Empty to Menu:"
:start
set isoPath=
for /f "delims=" %%i in ('powershell -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; $f = New-Object System.Windows.Forms.OpenFileDialog; $f.Filter = 'ISO file (*.iso)|*.iso|All Files (*.*)|*.*'; if($f.ShowDialog() -eq 'OK') { $f.FileName }"
') do set isoPath=%%i

if "%isoPath%"=="" powershell write-host -fore darkyellow NOT Selected ISO & goto def
goto isp
:def
echo --------------------Path to distrib----------------------
set Fullpath=
set /p Fullpath="Enter Full path distrib(bef.\sources) : "
if "%Fullpath%"=="" powershell write-host -fore darkyellow Path is Empty & goto inf
for /F %%I in ('powershell -Command "(Test-Path -Path '%Fullpath%')"') do set TPath=%%I
If %TPath%==False powershell write-host -fore darkyellow 'Path is Invalid"," Pls to correct "&" enter again.' & powershell write-host -fore darkgray 'Prefer Short Paths without Spaces or invalid characters.' & goto def
goto fold
:isp
echo --------------------ISO Init-----------------------------

echo Choosed "%isoPath%"
set isoDrive=
for /f "tokens=1,2 delims=," %%A in ('powershell -NoProfile -Command "Get-DiskImage -ImagePath '%isoPath%' | Get-Volume | Select-Object -ExpandProperty DriveLetter"') do set "isoDrive=%%A"
if defined isoDrive (
powershell Write-Host "Dismounting Iso..." -Foregroundcolor darkgray
powershell -Command "Dismount-DiskImage -ImagePath '%isoPath%'" > nul
powershell write-host -fore cyan Iso at drive %isoDrive%: was unmount.
goto isp
)
powershell write-host -fore darkyellow 'Check/Unpack ' -NoNewline & pause

for %%A in ("%isoPath%") do set "drive=%%~dA\"
If not exist "%drive%ModDistrib" mkdir "%drive%ModDistrib"
set out=%drive%ModDistrib\
for %%i in ("%isoPath%") do set "isoName=%%~ni"
powershell write-host -fore yellow iso unpack Dir : %out%
set Fullpath=%out%%isoName%
If exist "%out%%isoName%" (
echo Folder '%isoName%' already exist.
goto fold
 )
powershell write-host -fore darkgray Unpacking Iso...
for /f %%L in ('powershell -Command "$free = ([char[]](67..90) | ? { -not (Get-PSDrive $_ -ErrorAction SilentlyContinue) })[0]; echo $free"') do set newLetter=%%L:

reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\AutoplayHandlers" /v "DisableAutoplay" /t REG_DWORD /d 1 /f > nul
powershell -Command "$mount = Mount-DiskImage -ImagePath '%isoPath%' -NoDriveLetter -PassThru; $volId = ($mount | Get-Volume).UniqueId; mountvol %newLetter% $volId"
If not exist "%out%%isoName%" mkdir "%out%%isoName%"
robocopy %newLetter%\ "%out%%isoName%" /E /A-:SH > nul
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\AutoplayHandlers" /v "DisableAutoplay" /t REG_DWORD /d 0 /f > nul
powershell Dismount-DiskImage -ImagePath '%isoPath%' > nul
:fold
echo.--------------------Folders init-------------------------
if not exist "%Fullpath%\sources\install.*" powershell write-host -fore darkyellow  Entered Dir not contain 'install.wim' Pls, choose again & goto def
powershell write-host -fore yellow InPath : %Fullpath%
attrib -r "%Fullpath%\*.*" /s /d
for %%I in ("%Fullpath%\.") do set "isoName=%%~nxI"
for %%i in ("%Fullpath%.") do set "out=%%~dpi"
powershell write-host -fore yellow OutDir : %out%
if exist "%Fullpath%\sources\install.wim" goto inf

:esd
echo.
IF NOT EXIST "%Fullpath%\sources\install.esd" GOTO esds
SET "esd=%Fullpath%\sources\install.esd"
powershell write-host -fore yellow Selected path: "%esd%"
SET choice=
SET /p "choice=Enter(cont.)/S(select ESD)/M(to Menu): "
IF /i "%choice%"=="S" goto esds
IF /i "%choice%"=="" goto esdex
IF /i "%choice%"=="M" goto inf
goto esd
:esds
powershell write-host -fore darkyellow Pls, choose Install.ESD for Export:
set esd=
for /f "delims=" %%i in ('powershell -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; $f = New-Object System.Windows.Forms.OpenFileDialog; $f.Filter = 'Install ESD (*.esd)|*.esd|All Files (*.*)|*.*'; if($f.ShowDialog() -eq 'OK') { $f.FileName }"
') do set esd=%%i
IF NOT DEFINED esd (
    ECHO NOT Choiced ESD to import & goto inf
) ELSE (
powershell write-host -fore yellow Choosed Wim: %esd%
)
for %%i in ("%esd%\..\..") do set "Fullpath=%%~fi"
:esdex
dism /get-wiminfo /wimfile:"%esd%"
echo ---------------Export ESD index to WIM image-------------
If exist "%Fullpath%\sources\install.wim" powershell write-host -fore darkyellow 'Destination wim image exists, esd indexes will be imported. Empty to Menu.'
set rein=
echo Enter ESD indexes separated by spaces,like(5, 1, 2) : 
set /p rein=
if "%rein%"=="" powershell write-host -fore darkyellow NOT Entered Value & goto inf
powershell write-host -fore darkgray Sorting...
for /f "delims=" %%i in ('powershell -Command "('%rein%,' -split ' ' | Sort { [int]$_ }) -join ' '"') do set sein=%%i
powershell write-host -fore yellow Selected ESD to Wim Index: '%sein%'
powershell write-host -fore cyan Will open minimized PS window '''keep AWAKE''' to prevent Sleep.
pause
start /min powershell -WindowStyle Minimized -Command "$Host.UI.RawUI.WindowTitle = 'Keep AWAKE'; $w = New-Object -ComObject WScript.Shell; while($true) { $w.SendKeys('{SCROLLLOCK}'); Start-Sleep -Seconds 60 }"pause

set i=0 
 for %%a in (%sein%) do (
    set /a i+=1
    DISM /Export-Image /SourceImageFile:"%esd%" /SourceIndex:%%a /DestinationImageFile:"%Fullpath%\sources\install.wim" /Compress:fast
    powershell write-host -fore darkyellow ESD Index:%%a was converted
)
 
echo.
taskkill /IM powershell.exe /F > nul
powershell write-host -fore cyan PS window '''keep AWAKE''' was closed.
powershell write-host -fore yellow ESD to WIM of Index:%sein% was Exported ! & goto inf
:con
echo --------------Convert Wim index to ESD image-------------
set rein=
echo Enter WIM indexes separated by spaces,like(5, 1, 2) : 
set /p rein=
if "%rein%"=="" powershell write-host -fore darkyellow NOT Enter Value & goto sel
powershell write-host -fore darkgray Sorting...
for /f "delims=" %%i in ('powershell -Command "('%rein%,' -split ' ' | Sort { [int]$_ }) -join ' '"') do set sein=%%i
powershell write-host -fore yellow Selected WIM to ESD Index: '%sein%'
powershell write-host "Note:This process will require significant resources and time !" -Foregroundcolor Darkred -BackgroundColor yellow
powershell write-host -fore cyan Will open minimized PS window '''keep AWAKE''' to prevent Sleep.
powershell write-host -fore darkgray '(old install.esd will be install.esd.back)'
pause
start /min powershell -WindowStyle Minimized -Command "$Host.UI.RawUI.WindowTitle = 'Keep AWAKE'; $w = New-Object -ComObject WScript.Shell; while($true) { $w.SendKeys('{SCROLLLOCK}'); Start-Sleep -Seconds 60 }"pause
if exist "%Fullpath%\sources\install.esd" move "%Fullpath%\sources\install.esd" "%Fullpath%\sources\install.esd.back"
set i=0
for %%a in (%sein%) do (
    set /a i+=1
dism /Export-Image /SourceImageFile:"%Fullpath%\sources\install.wim" /SourceIndex:%%a /DestinationImageFile:"%Fullpath%\sources\install.esd" /compress:recovery
powershell write-host -fore darkyellow WIM Index:%%a was converted
 )
echo.
taskkill /IM powershell.exe /F > nul
powershell write-host -fore cyan PS window '''keep AWAKE''' was closed.
powershell write-host -fore yellow WIM to ESD  of Index:%sein% was converted ! & goto inf

:inf
if exist "%Fullpath%\sources\install.esd" echo. & echo.--------------------ESD WIM Info-------------------- & powershell -Command "$ProgressPreference='SilentlyContinue'; dism /Get-WimInfo /WimFile:'%Fullpath%\sources\install.esd' | %% { Write-Host $_ -ForegroundColor Cyan }"
echo.
echo.--------------------Install Wim Info---------------------
if not exist "%Fullpath%\sources\Install.wim" goto install_error
powershell -Command "$ProgressPreference = 'SilentlyContinue'; dism /get-wiminfo /wimfile:'%Fullpath%\sources\install.wim'"
if %ERRORLEVEL% equ 0 goto boot_inf
:install_error
powershell -Command "Write-Host 'install.wim not selected.' -ForegroundColor Red"
powershell -Command "Write-Host 'Export ESD>WIM(S), Rename UpdPack(U), Validate autounattend(A) are available.' -ForegroundColor darkyellow"
:boot_inf
echo.
echo.--------------------boot wim Info------------------------
if not exist "%Fullpath%\sources\boot.wim" goto boot_error
powershell -Command "$ProgressPreference = 'SilentlyContinue'; $out = dism /get-wiminfo /wimfile:'%Fullpath%\sources\boot.wim'; if ($LASTEXITCODE -ne 0 -or -not $out) { exit 1 }; $out | ForEach-Object { if ($_ -match 'Index\s*:\s*\d+') { Write-Host $_ -ForegroundColor Cyan } elseif ($_ -match 'Name\s*:') { Write-Host $_ -ForegroundColor Green } elseif ($_ -match 'Size\s*:') { Write-Host $_ -ForegroundColor Yellow } else { Write-Host $_ } }"
if %ERRORLEVEL% equ 0 goto sel
:boot_error
powershell -Command "Write-Host 'boot wim is missing or modifyed' -ForegroundColor Red"
echo.
:sel
echo.----------------------------------Menu------------------------------------
powershell write-host -fore darkgray 'Mount Distr(M) for Extract "&" Replace components'
@echo Mod Distr(M), Exp/Imp/Ren Distr(E), Remove index Distr(R), Export ESD^>WIM(S), Info Distr(I)
@echo BypassTPM(P),BypassNRO(F),Rem Defender and Update(D),Add Autounattend(A),Convert Wim^>ESD(C)
@echo Make Iso(N), Upd/Mod Install Wim(U), Upd/Mod Boot Wim(W), Dual-Boot Iso(L), Back(B)?
SET choice=
SET /p choice=Pls, enter M/E/R/S/P/F/D/A/C/I/N/U/W/L/B: 
IF NOT '%choice%'=='' SET choice=%choice:~0,1%
IF /i '%choice%'=='M' goto ext
IF /i '%choice%'=='E' goto por
IF /i '%choice%'=='R' goto del
IF /i '%choice%'=='S' goto esd
IF /i '%choice%'=='P' goto bpres
IF /i '%choice%'=='F' goto bpnro
IF /i '%choice%'=='d' goto exd
IF /i '%choice%'=='A' goto anat
IF /i '%choice%'=='C' goto con
IF /i '%choice%'=='I' goto det
IF /i '%choice%'=='N' goto iso
IF /i '%choice%'=='U' goto adpk
IF /i '%choice%'=='W' goto adpkr
IF /i '%choice%'=='L' goto mlpb
IF /i '%choice%'=='B' goto start
goto sel

:iso
echo.--------------------Make Iso Distr------------------------------
if exist "%Fullpath%\autounattend.xml" ( set "iso=1" & goto pars )
:isount
if not exist "%~dp0Oscdimg.exe" (
powershell write-host -fore darkyellow Missed Oscdimg. To download & pause
powershell -command "Start-BitsTransfer -Source 'https://msdl.microsoft.com/download/symbols/oscdimg.exe/688CABB065000/oscdimg.exe' -Destination '%~dp0'"
if exist "%~dp0Oscdimg.exe" powershell write-host -fore darkyellow Now exist Oscdimg. To build Iso & pause
 )
set is=
if exist "%out%%isoName%.iso" set is=_New
powershell write-host -fore darkgray %isoName%%is%.iso is building...
Oscdimg -bootdata:2#p0,e,b"%Fullpath%"\boot\etfsboot.com#pEF,e,b"%Fullpath%"\efi\microsoft\boot\efisys.bin -o -h -m -u2 -udfver102 "%Fullpath%" %out%%isoName%%is%.iso
powershell write-host -fore yellow Succefully maked %out%%isoName%%is%.iso & pause
goto sel

:det
echo.--------------------Wim Details Info------------------------------
set ind=
set /p "ind=Enter install index: "
if "%ind%"=="" echo Not Entered Value & pause & goto det
if %ind% equ +%ind% (
set ind=%ind%
) else (
echo %ind% is NOT a digit.
    goto det
)
dism /Get-ImageInfo /ImageFile:"%Fullpath%\sources\Install.wim" /Index:%ind% >nul 2>&1
if %errorlevel% equ 0 (
    dism /get-wiminfo /wimfile:"%Fullpath%\sources\install.wim" /Index:%ind%
) else (
    powershell write-host -fore red Entered Index':'%ind% does not exist in the specified image file.
    echo To enter other Index
    pause
    goto det
)
dism /Get-ImageInfo /ImageFile:"%Fullpath%\sources\boot.wim" /Index:1 >nul 2>&1
if %errorlevel% equ 0 (
     powershell -Command "dism /get-wiminfo /wimfile:'%Fullpath%\sources\boot.wim' /Index:1  | ForEach-Object { if ($_ -match '^([^:]+):(.*)$') { Write-Host $Matches[1] -ForegroundColor Yellow -NoNewline; Write-Host ':' -NoNewline; Write-Host $Matches[2] -ForegroundColor Green } else { Write-Host $_ -ForegroundColor Cyan } }"

)
dism /Get-ImageInfo /ImageFile:"%Fullpath%\sources\boot.wim" /Index:2 >nul 2>&1
if %errorlevel% equ 0 (
    powershell -Command "dism /get-wiminfo /wimfile:'%Fullpath%\sources\boot.wim' /Index:2  | ForEach-Object { if ($_ -match '^([^:]+):(.*)$') { Write-Host $Matches[1] -ForegroundColor Yellow -NoNewline; Write-Host ':' -NoNewline; Write-Host $Matches[2] -ForegroundColor Green } else { Write-Host $_ -ForegroundColor Cyan } }"

)
goto sel

:anat
powershell -NoProfile -Command "Write-Host 'Choose an autounattend XML to apply:' -ForegroundColor DarkYellow"
set "axml="
for /f "delims=" %%i in ('powershell -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; $f = New-Object System.Windows.Forms.OpenFileDialog; $f.Filter = 'autounattend XML (*.xml)|*.xml|All Files (*.*)|*.*'; if($f.ShowDialog() -eq 'OK') { $f.FileName }"') do set "axml=%%i"

IF NOT DEFINED axml (
    echo [!] No autounattend XML chosen.
    goto sel
) ELSE (
    :: Run the inline validation script. Returns Exit Code 0 on success, and Exit Code 1 on error.
    powershell -ExecutionPolicy Bypass -Command "$ErrorActionPreference = 'Stop'; try { [xml]$x = Get-Content '%axml%'; $passes = $x.SelectNodes('//*[local-name()=''pass'' and @name=''offlineServicing'']'); if ($passes) { Write-Host 'SUCCESS: XML is valid and contains offlineServicing pass.' -ForegroundColor Green; exit 0 } else { Write-Warning 'Apply-autounattend may fail: Missing offlineServicing pass.'; exit 1 } } catch { Write-Warning ('XML Syntax Error: ' + $_.Exception.Message); exit 1 }"

    :: Check error level from the PowerShell validation command
    if errorlevel 1 (
        @powershell -Command "Write-Host 'Add autounattend.xml skipped due to XML validation failure.' -ForegroundColor Red"
        goto sel
    ) else (
    if "%Fullpath%"=="" goto sel
        copy /y "%axml%" "%Fullpath%\autounattend.xml"
        @powershell -Command "Write-Host 'Add autounattend.xml was successful after XML validation.' -ForegroundColor Yellow"
    )
)
goto pars

:del
echo ----------Remove image of index-------------
set rein=
echo Enter install indexes separated by spaces,like(5, 1, 2) : 
set /p rein=
if "%rein%"=="" powershell write-host -fore darkyellow NOT Enter Value & goto sel
powershell write-host -fore darkgray Sorting...
for /f "delims=" %%i in ('powershell -Command "('%rein%,' -split ' ' | Sort { [int]$_ }) -join ' '"') do set sein=%%i
powershell write-host -fore yellow Selected WIM index to remove: '%sein%'
for /f "delims=" %%i in ('powershell -Command "('%rein%,' -split ' ' | Sort-Object -Descending { [int]$_ }) -join ' '"') do set ein=%%i
pause
set i=0
for %%a in (%sein%) do (
    set /a i+=1
dism /Delete-Image /ImageFile:"%Fullpath%\sources\install.wim" /Index:%%a
powershell write-host -fore darkyellow Index:%%a was removed
 )
echo.
powershell write-host -fore yellow WIM Index:%sein% of image was removed !
echo.
setlocal enabledelayedexpansion
set index=1
:loopd
:: Check if the index exists before attempting to export
Dism /Get-WimInfo /WimFile:"%FullPath%\sources\install.wim" /Index:%index% >nul 2>&1
if %errorlevel% neq 0 (
    echo.
    echo All available indexes have been successfully exported.
goto moved
)
echo Export of remaining index %index%...
Dism /Export-Image /SourceImageFile:"%FullPath%\sources\install.wim" /SourceIndex:%index% /DestinationImageFile:"%FullPath%\sources\optimized.wim" > nul
set /a index+=1
goto loopd
: moved
move /y "%Fullpath%\sources\optimized.wim" "%Fullpath%\sources\install.wim"
goto inf
:por
echo ----------Export/Import/Boot image of index-------------
powershell write-host -fore darkgray 'Details info: import Wim (I), import Boot (B), Delete Boot Distr(D)' 
@echo Export Wim of Distr(E), Import Wim to Distr(I), Import Boot to Distr(B),
@echo Rename image of Wim(N), Delete Boot image of Distr(D), Back to Menu(M)?
SET choice=
SET /p choice=Pls, enter E/I/B/N/D/M: 
IF NOT '%choice%'=='' SET choice=%choice:~0,1%
IF /i '%choice%'=='E' goto dex
IF /i '%choice%'=='I' goto imp
IF /i '%choice%'=='B' goto ibp
IF /i '%choice%'=='N' goto imn
IF /i '%choice%'=='D' goto ibd
IF /i '%choice%'=='M' goto inf
goto por

:ibd
dism /get-wiminfo /wimfile:"%Fullpath%\sources\boot.wim"
:dlx
set ind=
set /p "ind=Enter remove boot index(empty to Menu): "
if "%ind%"=="" echo Not Entered Value & goto por
if %ind% equ +%ind% (
set ind=%ind%
) else (
echo %ind% is NOT a digit.
    goto dlx
)
dism /get-wiminfo /wimfile:"%Fullpath%\sources\boot.wim" /Index:%ind%
:bdch
SET choice=
SET /p "choice=Enter(cont.)/B(back): "
IF /i '%choice%'=='B' goto por
IF /i '%choice%'=='' goto bdi
goto bdch
:bdi
powershell write-host -fore yellow Choosed delete index: %ind%
pause
dism /Delete-Image /ImageFile:"%Fullpath%\sources\boot.wim" /Index:%ind%
::=====================================
setlocal enabledelayedexpansion
set index=1
:loopb
:: Check if the index exists before attempting to export
Dism /Get-WimInfo /WimFile:"%Fullpath%\sources\boot.wim" /Index:%index% >nul 2>&1
if %errorlevel% neq 0 (
    echo.
    echo All available indexes have been successfully exported.
goto moveb
)
echo Export of remaining index %index%...
Dism /Export-Image /SourceImageFile:"%FullPath%\sources\boot.wim" /SourceIndex:%index% /DestinationImageFile:"%FullPath%\sources\optimized.wim" > nul
set /a index+=1
goto loopb
: moveb
move /y "%Fullpath%\sources\optimized.wim" "%Fullpath%\sources\boot.wim"
::=====================================
dism /get-wiminfo /wimfile:"%Fullpath%\sources\boot.wim"
goto dlx

:dex
set ind=
set /p "ind=Enter install index: "
if "%ind%"=="" echo Not Entered Value & pause & goto dex
if %ind% equ +%ind% (
set ind=%ind%
) else (
echo %ind% is NOT a digit.
    goto dex
)
powershell write-host -fore yellow Choosed export index: %ind%
dism /get-wiminfo /wimfile:"%Fullpath%\sources\install.wim" /Index:%ind%
for /f "delims=" %%i in ('powershell -command "(Get-WindowsImage -ImagePath '%Fullpath%\sources\install.wim' -Index %ind%).ImageName"') do set nameExp=%%i
powershell write-host -fore yellow Cont. will: install_%nameExp%_%ind%.wim
:ewch
SET choice=
SET /p "choice=Enter(export)/R(replace): "
IF /i '%choice%'=='R' goto ewr
IF /i '%choice%'=='' goto ewn
goto ewch
:ewn
if exist "%out%install_%nameExp%_Exp_%ind%.wim" DEL /S /Q "%out%install_%nameExp%_Exp_%ind%.wim" > nul
Dism /Export-Image /SourceImageFile:"%Fullpath%\sources\install.wim" /SourceIndex:%ind% /DestinationImageFile:"%out%install_%nameExp%_Exp_%ind%.wim" /DestinationName:"%nameExp%" 
powershell write-host -fore cyan Exported' ':"%out%install_%nameExp%_Exp_%ind%.wim"
goto por
:ewr
if exist "%out%install_%nameExp%_%ind%.wim" DEL /S /Q "%out%install_%nameExp%_%ind%.wim" > nul
Dism /Export-Image /SourceImageFile:"%Fullpath%\sources\install.wim" /SourceIndex:%ind% /DestinationImageFile:"%out%install_%nameExp%_%ind%.wim" /DestinationName:"%nameExp%" 
move "%out%install_%nameExp%_%ind%.wim" "%Fullpath%\sources\install.wim"
powershell write-host -fore cyan Replaced' ':"%Fullpath%\sources\install.wim"
goto por

:ibp
echo.
powershell write-host -fore darkyellow Boot Wim of Distr:
dism /get-wiminfo /wimfile:"%Fullpath%\sources\boot.wim"
set wnm=
for /f "delims=" %%i in ('powershell -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; $f = New-Object System.Windows.Forms.OpenFileDialog; $f.Filter = 'Boot Wim (*.wim)|*.wim|All Files (*.*)|*.*'; if($f.ShowDialog() -eq 'OK') { $f.FileName }"
') do set wnm=%%i
IF NOT DEFINED wnm (
    ECHO NOT Choiced Wim to import & goto por
) ELSE (
powershell write-host -fore yellow Choosed Wim: "%wnm%"
dism /get-wiminfo /wimfile:"%wnm%"
)
:ieb
set ind=
set /p "ind=Enter for import boot index(empty to Menu): "
if "%ind%"=="" echo Not Entered Value & goto por
if %ind% equ +%ind% (
set ind=%ind%
) else (
echo %ind% is NOT a digit.
    goto ieb
)
powershell write-host -fore yellow Choosed import index: %ind%
dism /get-wiminfo /wimfile:"%wnm%" /Index:%ind%
set image_name=
for /f "usebackq delims=" %%i in (`powershell -NoProfile -Command "(Get-WindowsImage -ImagePath '"%wnm%"' -Index %ind%).ImageName"`) do set "image_name=%%i"
set desc=%image_name%
for /F "tokens=1,2 delims=#" %%a in ('"prompt #$H#$E# & echo on & for %%b in (1) do rem"') do set "ESC=%%b"
<nul set /p "=%ESC%[33mEnter Name for imported wim index(default: %image_name% ):%ESC%[0m "
set /p "desc=
echo To import above image index with name:[36m "%desc%"[0m

:iwch
SET choice=
SET /p "choice=Enter(cont.)/B(back): "
IF /i '%choice%'=='B' goto por
IF /i '%choice%'=='' goto iwd
goto iwch
:iwd
powershell write-host -fore yellow To import Details Boot image index %ind% into Wim Boot Distr:
pause
Dism /Export-Image /SourceImageFile:"%wnm%" /SourceIndex:%ind% /DestinationImageFile:"%out%new.wim" /DestinationName:"%desc%"
Dism /Export-Image /SourceImageFile:"%out%new.wim" /SourceIndex:1 /DestinationImageFile:"%Fullpath%\sources\boot.wim" /DestinationName:"%desc%"
dism /get-wiminfo /wimfile:"%Fullpath%\sources\boot.wim"
del /f /q "%out%new.wim"
pause
goto ieb
:::::::::::::::::::::::::::::::::::::====================================
:imn
echo.
powershell write-host -fore darkyellow Install Wim of Distr:
set wnm=
for /f "delims=" %%i in ('powershell -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; $f = New-Object System.Windows.Forms.OpenFileDialog; $f.Filter = 'Install/Boot Wim (*.wim)|*.wim|All Files (*.*)|*.*'; if($f.ShowDialog() -eq 'OK') { $f.FileName }"
') do set wnm=%%i
IF NOT DEFINED wnm (
    ECHO NOT Choiced Wim to Rename & goto por
) ELSE (
powershell write-host -fore yellow Choosed Wim: %wnm%
dism /get-wiminfo /wimfile:"%wnm%"
)
:iexn
set ind=
set /p "ind=Enter wim index to Rename(empty to Menu): "
if "%ind%"=="" echo Not Entered Value & goto por
if %ind% equ +%ind% (
set ind=%ind%
) else (
echo %ind% is NOT a digit.
    goto iexn
)
powershell write-host -fore yellow Choosed wim index: %ind%
dism /get-wiminfo /wimfile:"%wnm%" /Index:%ind%
set image_name=
for /f "usebackq delims=" %%i in (`powershell -NoProfile -Command "(Get-WindowsImage -ImagePath '"%wnm%"' -Index %ind%).ImageName"`) do set "image_name=%%i"
set desc=%image_name%
for /F "tokens=1,2 delims=#" %%a in ('"prompt #$H#$E# & echo on & for %%b in (1) do rem"') do set "ESC=%%b"
<nul set /p "=%ESC%[33mEnter Name for imported wim index(default: %image_name% ):%ESC%[0m "
set /p "desc=

echo To rename above image with Name:[36m "%desc%"[0m
:imcn
SET choice=
SET /p "choice=Enter(cont.)/B(back): "
IF /i '%choice%'=='B' goto iexn
IF /i '%choice%'=='' goto imdn
goto imcn
:imdn

:: Find the total number of indexes in the WIM file
setlocal enabledelayedexpansion
for /f "tokens=2 delims=:" %%A in ('dism /Get-WimInfo /WimFile:"%wnm%" ^| findstr /C:"Index :"') do (
    set "total_ind=%%A"
)
:: Clean spaces from the total index count
set "total_ind=%total_ind: =%"
if "%total_ind%"=="1" (
    Dism /Export-Image /SourceImageFile:"%wnm%" /SourceIndex:%ind% /DestinationImageFile:"%out%new.wim" /DestinationName:"%desc%"
    del /f /q "%wnm%"
    move /y "%out%new.wim" "%wnm%"
) else (
    Dism /Export-Image /SourceImageFile:"%wnm%" /SourceIndex:%ind% /DestinationImageFile:"%out%new.wim" /DestinationName:"%desc%"
    dism /Delete-Image /ImageFile:"%wnm%" /Index:%ind%
    Dism /Export-Image /SourceImageFile:"%out%new.wim" /SourceIndex:1 /DestinationImageFile:"%wnm%" /DestinationName:"%desc%"
    del /f /q "%out%new.wim"
)
dism /get-wiminfo /wimfile:"%wnm%"
goto iexn
:::::::::::::::::::::::::::::::::::::====================================

:imp
echo.
powershell write-host -fore darkyellow Install Wim of Distr:
dism /get-wiminfo /wimfile:"%Fullpath%\sources\install.wim"
set wnm=
for /f "delims=" %%i in ('powershell -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; $f = New-Object System.Windows.Forms.OpenFileDialog; $f.Filter = 'Install Wim (*.wim)|*.wim|All Files (*.*)|*.*'; if($f.ShowDialog() -eq 'OK') { $f.FileName }"
') do set wnm=%%i
IF NOT DEFINED wnm (
    ECHO NOT Choiced Wim to import & goto por
) ELSE (
powershell write-host -fore yellow Choosed Wim: %wnm%
dism /get-wiminfo /wimfile:"%wnm%"
)
:iex
set ind=
set /p "ind=Enter for import install index(empty to Menu): "
if "%ind%"=="" echo Not Entered Value & goto por
if %ind% equ +%ind% (
set ind=%ind%
) else (
echo %ind% is NOT a digit.
    goto iex
)
powershell write-host -fore yellow Choosed import index: %ind%
dism /get-wiminfo /wimfile:"%wnm%" /Index:%ind%
set image_name=
for /f "usebackq delims=" %%i in (`powershell -NoProfile -Command "(Get-WindowsImage -ImagePath '"%wnm%"' -Index %ind%).ImageName"`) do set "image_name=%%i"
set desc=%image_name%
for /F "tokens=1,2 delims=#" %%a in ('"prompt #$H#$E# & echo on & for %%b in (1) do rem"') do set "ESC=%%b"
<nul set /p "=%ESC%[33mEnter Name for imported wim index(default: %image_name% ):%ESC%[0m "
set /p "desc=

echo To import above image index with name:[36m "%desc%"[0m
:imch
SET choice=
SET /p "choice=Enter(cont.)/B(back): "
IF /i '%choice%'=='B' goto por
IF /i '%choice%'=='' goto imd
goto imch
:imd

Dism /Export-Image /SourceImageFile:"%wnm%" /SourceIndex:%ind% /DestinationImageFile:"%out%new.wim" /DestinationName:"%desc%"
Dism /Export-Image /SourceImageFile:"%out%new.wim" /SourceIndex:1 /DestinationImageFile:"%Fullpath%\sources\install.wim" /DestinationName:"%desc%"
dism /get-wiminfo /wimfile:"%Fullpath%\sources\install.wim"
del /f /q "%out%new.wim"
echo.
if not exist "%Fullpath%\autounattend.xml" (
    goto iex
)
:pars
echo Processing autounattend.xml...
:: Use PowerShell to cleanly remove the InstallFrom node using XML parsing
powershell -NoProfile -Command ^
    "[xml]$xml = Get-Content -Path '%Fullpath%\autounattend.xml' -Encoding UTF8; " ^
    "$node = $xml.unattend.settings.component.ImageInstall.OSImage.InstallFrom; " ^
    "if ($node) { " ^
    "    [void]$node.ParentNode.RemoveChild($node); " ^
    "    $xml.Save('%Fullpath%\autounattend.xml'); " ^
    "    Write-Host '[SUCCESS] Successfully parsed autounattend.xml.' -ForegroundColor cyan; " ^
    "} else { " ^
    "    Write-Host '[INFO] Autounattend.xml already parsed.' -ForegroundColor darkgray; " ^
    "}"
IF "%iso%"=="1" ( set "iso=" & goto isount )
IF "%duat%"=="1" ( set "duat=" & goto isod )
IF DEFINED axml ( set "axml=" & goto sel )
goto iex

:exd
echo ----------Mount image of index-------------
:mdex
set ind=
set /p "ind=Enter install index: "
if "%ind%"=="" echo Not Entered Value & pause & goto mdex
if %ind% equ +%ind% (
    set ind=%ind%
) else (
    echo %ind% is NOT a digit.
    goto mdex
)

dism /Get-ImageInfo /ImageFile:"%Fullpath%\sources\Install.wim" /Index:%ind% >nul 2>&1
if %errorlevel% equ 0 (
    If not exist "%out%AIKMount" mkdir "%out%AIKMount"
    dism /mount-wim /wimfile:"%Fullpath%\sources\Install.wim" /index:%ind% /mountdir:"%out%AIKMount"
) else (
    powershell write-host -fore red Entered Index':'%ind% does not exist in the specified image file.
    echo To enter other Index
    pause
    goto mdex
)
powershell write-host -fore cyan Install.wim was mounted in %out%AIKMount '!'

echo [2/8] Loading offline SOFTWARE, SYSTEM, and DEFAULT user registries...
takeown /f "%out%AIKMount\Windows\System32\config\SOFTWARE*" /a >nul 2>&1
icacls "%out%AIKMount\Windows\System32\config\SOFTWARE*" /grant *S-1-5-32-544:F >nul 2>&1
reg load HKLM\WimSoftware "%out%AIKMount\Windows\System32\config\SOFTWARE" >nul 2>&1

takeown /f "%out%AIKMount\Windows\System32\config\SYSTEM*" /a >nul 2>&1
icacls "%out%AIKMount\Windows\System32\config\SYSTEM*" /grant *S-1-5-32-544:F >nul 2>&1
reg load HKLM\WimSystem "%out%AIKMount\Windows\System32\config\SYSTEM" >nul 2>&1

takeown /f "%out%AIKMount\Users\Default\NTUSER.DAT*" /a >nul 2>&1
icacls "%out%AIKMount\Users\Default\NTUSER.DAT*" /grant *S-1-5-32-544:F >nul 2>&1
reg load HKLM\WimDefault "%out%AIKMount\Users\Default\NTUSER.DAT" >nul 2>&1

echo [3/8] Unhiding Defender and AI CBS packages via PowerShell...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$sid = New-Object System.Security.Principal.SecurityIdentifier('S-1-5-32-544'); " ^
  "$base = 'HKLM:\WimSoftware\Microsoft\Windows\CurrentVersion\Component Based Servicing\Packages'; " ^
  "$pkgs = Get-ChildItem $base | Where-Object { $_.PSChildName -like '*Windows-Defender*' -or $_.PSChildName -like '*Windows-AI*' -or $_.PSChildName -like '*Copilot*' }; " ^
  "foreach ($p in $pkgs) { " ^
  "  $path = $p.PSPath; " ^
  "  $acl = Get-Acl $path; " ^
  "  $acl.SetOwner($sid); " ^
  "  $rule = New-Object System.Security.AccessControl.RegistryAccessRule($sid,'FullControl','ContainerInherit,ObjectInherit','None','Allow'); " ^
  "  $acl.SetAccessRule($rule); " ^
  "  Set-Acl $path $acl; " ^
  "  Set-ItemProperty -Path $path -Name 'Visibility' -Value 1 -Type DWord -Force; " ^
  "  if (Test-Path \"$path\Owners\") { Remove-Item \"$path\Owners\" -Recurse -Force } " ^
  "}"

echo [4/8] Disabling Windows Update, AI, Copilot, Recall, and Telemetry in offline registry...
:: Disable Windows Update (wuauserv, UsoSvc, WaaSMedicSvc) and Telemetry Services (DiagTrack, dmwappushservice)
for %%s in (wuauserv UsoSvc WaaSMedicSvc DiagTrack dmwappushservice diagnosticshub.standardcollector.service) do (
    reg add "HKLM\WimSystem\ControlSet001\Services\%%s" /v "Start" /t REG_DWORD /d 4 /f >nul 2>&1
)

:: Apply Group Policy to disable Automatic Updates
reg add "HKLM\WimSoftware\Policies\Microsoft\Windows\WindowsUpdate\AU" /v "NoAutoUpdate" /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKLM\WimSoftware\Policies\Microsoft\Windows\WindowsUpdate\AU" /v "AUOptions" /t REG_DWORD /d 1 /f >nul 2>&1

:: Disable Telemetry, Data Collection, Feedback, and Advertising ID
reg add "HKLM\WimSoftware\Policies\Microsoft\Windows\DataCollection" /v "AllowTelemetry" /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKLM\WimSoftware\Policies\Microsoft\Windows\DataCollection" /v "AllowDesktopAnalyticsProcessing" /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKLM\WimSoftware\Policies\Microsoft\Windows\DataCollection" /v "DoNotShowFeedbackNotifications" /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKLM\WimSoftware\Policies\Microsoft\Windows\AdvertisingInfo" /v "DisabledByGroupPolicy" /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKLM\WimSoftware\Microsoft\Windows\CurrentVersion\Policies\DataCollection" /v "AllowTelemetry" /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKLM\WimDefault\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo" /v "Enabled" /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKLM\WimDefault\Software\Microsoft\Windows\CurrentVersion\Privacy" /v "TailoredExperiencesWithDiagnosticDataEnabled" /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKLM\WimDefault\Software\Microsoft\Siuf\Rules" /v "NumberOfSIUFInPeriod" /t REG_DWORD /d 0 /f >nul 2>&1

:: Disable and hide Windows Copilot (Machine & Default User)
reg add "HKLM\WimSoftware\Policies\Microsoft\Windows\WindowsCopilot" /v "TurnOffWindowsCopilot" /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKLM\WimDefault\Software\Policies\Microsoft\Windows\WindowsCopilot" /v "TurnOffWindowsCopilot" /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKLM\WimDefault\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" /v "ShowCopilotButton" /t REG_DWORD /d 0 /f >nul 2>&1

:: Block Windows Recall, Click to Do, and AI Data Analysis (Machine & Default User)
reg add "HKLM\WimSoftware\Policies\Microsoft\Windows\WindowsAI" /v "AllowRecallEnablement" /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKLM\WimSoftware\Policies\Microsoft\Windows\WindowsAI" /v "DisableAIDataAnalysis" /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKLM\WimSoftware\Policies\Microsoft\Windows\WindowsAI" /v "DisableClickToDo" /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKLM\WimDefault\Software\Policies\Microsoft\Windows\WindowsAI" /v "DisableAIDataAnalysis" /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKLM\WimDefault\Software\Policies\Microsoft\Windows\WindowsAI" /v "DisableClickToDo" /t REG_DWORD /d 1 /f >nul 2>&1

:: Disable AI features in Paint, Notepad, and Edge
reg add "HKLM\WimSoftware\Policies\Microsoft\Windows\Paint" /v "DisableImageCreator" /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKLM\WimSoftware\Policies\Microsoft\Windows\Paint" /v "DisableCocreator" /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKLM\WimSoftware\Policies\Microsoft\Windows\Paint" /v "DisableGenerativeFill" /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKLM\WimSoftware\Policies\WindowsNotepad" /v "DisableAIFeatures" /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKLM\WimSoftware\Policies\Microsoft\Edge" /v "HubsSidebarEnabled" /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKLM\WimSoftware\Policies\Microsoft\Edge" /v "CopilotCDPPageContext" /t REG_DWORD /d 0 /f >nul 2>&1

echo [5/8] Unloading offline registries...
reg unload HKLM\WimDefault >nul 2>&1
reg unload HKLM\WimSoftware >nul 2>&1
reg unload HKLM\WimSystem >nul 2>&1

echo [6/8] Removing Defender, AI, Copilot, Recall, and neutralizing Update/Telemetry executables...
for /f "tokens=4" %%i in ('dism /image:"%out%AIKMount" /get-packages ^| findstr /i "Windows-Defender Windows-AI Copilot"') do (
    echo Removing package: %%i
    dism /image:"%out%AIKMount" /remove-package /packagename:%%i >nul 2>&1
)

:: Disable Windows Recall optional feature
echo Disabling Recall feature...
dism /image:"%out%AIKMount" /Disable-Feature /FeatureName:Recall /Remove >nul 2>&1

:: Remove Windows Security (SecHealthUI), Copilot, and AI AppX packages if present
for /f "tokens=3" %%a in ('dism /image:"%out%AIKMount" /Get-ProvisionedAppxPackages ^| findstr /i "SecHealthUI Copilot Windows.Ai BingSearch"') do (
    echo Removing Appx: %%a
    dism /image:"%out%AIKMount" /Remove-ProvisionedAppxPackage /PackageName:%%a >nul 2>&1
)

:: Neutralize Update and Telemetry executables so Windows cannot re-enable them
for %%f in (UsoClient.exe WaaSMedicAgent.exe CompatTelRunner.exe DeviceCensus.exe) do (
    if exist "%out%AIKMount\Windows\System32\%%f" (
        takeown /f "%out%AIKMount\Windows\System32\%%f" /a >nul 2>&1
        icacls "%out%AIKMount\Windows\System32\%%f" /grant *S-1-5-32-544:F >nul 2>&1
        ren "%out%AIKMount\Windows\System32\%%f" "%%f.bak" >nul 2>&1
    )
)

echo [7/8] Saving changes and unmounting WIM image...
dism /unmount-wim /mountdir:"%out%AIKMount" /commit
if %errorlevel% equ 0 (
    echo [8/8] Finalizing...
    If exist "%out%AIKMount" RMDIR /S /Q "%out%AIKMount" >nul 2>&1
    powershell write-host -fore green "Process completed successfully for Index: %ind%!"
) else (
    powershell write-host -fore red "Error: Failed to unmount and save changes for Index: %ind%!"
)
pause
goto inf

:ext
echo ----------Mount image of index-------------
:mdex
set ind=
set /p "ind=Enter install index: "
if "%ind%"=="" echo Not Entered Value & pause & goto mdex
if %ind% equ +%ind% (
set ind=%ind%
) else (
echo %ind% is NOT a digit.
    goto mdex
)

dism /Get-ImageInfo /ImageFile:"%Fullpath%\sources\Install.wim" /Index:%ind% >nul 2>&1
if %errorlevel% equ 0 (
    If not exist "%out%AIKMount" mkdir "%out%AIKMount"
    dism /mount-wim /wimfile:"%Fullpath%\sources\Install.wim" /index:%ind% /mountdir:"%out%AIKMount"
) else (
    powershell write-host -fore red Entered Index':'%ind% does not exist in the specified image file.
    echo To enter other Index
    pause
    goto mdex
)

powershell write-host -fore cyan Install.wim was mounted in %out%AIKMount '!'
xcopy /S /-I /Q /Y "%out%AIKMount\windows\system32\kernel32.dll" "%out%"
for /F %%I in ('powershell -Command "(Get-Item -LiteralPath '%out%kernel32.dll').VersionInfo.FileVersion"') do set kever=%%I
If not exist "%out%Build%kever%_ind_%ind%" mkdir "%out%Build%kever%_ind_%ind%"
if exist "%out%kernel32.dll" move "%out%kernel32.dll" "%out%Build%kever%_ind_%ind%\kernel32.dll"
powershell write-host -fore yellow 'kernel32.dll' was extracted !
set kern=
echo ----------Import Kernel32-------------
powershell write-host -fore darkyellow "IF NOT select File', 'will be only extract"
for /f "delims=" %%i in ('powershell -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; $f = New-Object System.Windows.Forms.OpenFileDialog; $f.Filter = 'kernel32 (*.dll)|*.dll|All Files (*.*)|*.*'; if($f.ShowDialog() -eq 'OK') { $f.FileName }"
') do set kern=%%i
IF NOT DEFINED kern (
    ECHO NOT Choiced Kernel32.dll to import
) ELSE (
echo Choiced Kernel32.dll will replace
takeown /f "%out%AIKMount\Windows\System32\LogFiles\WMI\RtBackup" /a /r /d y >nul 2>&1
icacls "%out%AIKMount\Windows\System32\LogFiles\WMI\RtBackup" /grant *S-1-5-32-544:F /t /c /q >nul 2>&1
if exist "%out%AIKMount\windows\system32\WebThreatDefSvc" takeown /f "%out%AIKMount\windows\system32\WebThreatDefSvc" > nul & icacls "%out%AIKMount\windows\system32\WebThreatDefSvc" /grant *S-1-5-32-544:F >nul 2>&1
takeown /f "%out%AIKMount\windows\system32\kernel32.dll" > nul & icacls "%out%AIKMount\windows\system32\kernel32.dll" /grant *S-1-5-32-544:F >nul 2>&1
move "%out%AIKMount\windows\system32\kernel32.dll" "%out%AIKMount\windows\system32\kernel32.dll.ax"
xcopy /S /-I /Q /Y "%kern%" "%out%AIKMount\windows\system32"
powershell write-host -fore yellow Choiced Kernel32.dll was replaced Successfully
)
takeown /f "%out%AIKMount\windows\system32\config\software" > nul & icacls "%out%AIKMount\windows\system32\config\software" /grant *S-1-5-32-544:F >nul 2>&1
reg load HKLM\WimRegistry "%out%AIKMount\windows\system32\config\software"
powershell write-host -fore darkgray .....................................
Echo Registry was loaded WimRegistry !
if exist "%out%WimVer.reg" DEL /S /Q "%out%WimVer.reg" > nul
echo Windows Registry Editor Version 5.00>> "%out%WimVer.reg"
echo.>> "%out%WimVer.reg"
echo [HKEY_LOCAL_MACHINE\WimRegistry\Microsoft\Windows NT\CurrentVersion]>> "%out%WimVer.reg"
setlocal ENABLEEXTENSIONS
set KEY_NAME=HKEY_LOCAL_MACHINE\WimRegistry\Microsoft\Windows NT\CurrentVersion
set VALUE_NAME=CurrentBuild
for /F "usebackq tokens=1,2,*" %%A IN (`reg query "%KEY_NAME%" /v "%VALUE_NAME%" 2^>nul ^| find "%VALUE_NAME%"`) do (
  echo "CurrentBuild"="%%C">> "%out%WimVer.reg"
  set Build="%%C"
)
set VALUE_NAME=ReleaseId
for /F "usebackq tokens=1,2,*" %%A IN (`reg query "%KEY_NAME%" /v "%VALUE_NAME%" 2^>nul ^| find "%VALUE_NAME%"`) do (
  echo "ReleaseId"="%%C">> "%out%WimVer.reg"
)
set VALUE_NAME=UBR
for /F "usebackq tokens=1,2,*" %%A IN (`reg query "%KEY_NAME%" /v "%VALUE_NAME%" 2^>nul ^| find "%VALUE_NAME%"`) do (
  echo "UBR"=dword:%%C>> "%out%WimVer.reg"
)
set VALUE_NAME=BuildLabEx
for /F "usebackq tokens=1,2,*" %%A IN (`reg query "%KEY_NAME%" /v "%VALUE_NAME%" 2^>nul ^| find "%VALUE_NAME%"`) do (
  echo "BuildLabEx"="%%C">> "%out%WimVer.reg"
)
set VALUE_NAME=BuildLab
for /F "usebackq tokens=1,2,*" %%A IN (`reg query "%KEY_NAME%" /v "%VALUE_NAME%" 2^>nul ^| find "%VALUE_NAME%"`) do (
  echo "BuildLab"="%%C">> "%out%WimVer.reg"
)

powershell -Command "(gc '%out%WimVer.reg') -replace 'WimRegistry', 'SOFTWARE' | Out-File -encoding Unicode '%out%Build%kever%_ind_%ind%\WimExp%Build%.reg'
DEL /S /Q "%out%WimVer.reg" > nul
powershell write-host -fore yellow 'WimExp%Build%.reg' was extracted !
set wrg=
echo ----------Import reg-------------
powershell write-host -fore darkyellow "IF NOT select File', 'will be only extract"
for /f "delims=" %%i in ('powershell -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; $f = New-Object System.Windows.Forms.OpenFileDialog; $f.Filter = 'Wim (*.reg)|*.reg|All Files (*.*)|*.*'; if($f.ShowDialog() -eq 'OK') { $f.FileName }"
') do set wrg=%%i
IF NOT DEFINED wrg (
    ECHO NOT Choiced Reg to import.
reg unload HKLM\WimRegistry
dism /unmount-wim /mountdir:"%out%AIKMount" /discard
) ELSE (
echo Choiced Reg file will replace
powershell -Command "(gc '%wrg%') -replace 'SOFTWARE', 'WimRegistry' | Out-File -encoding Unicode '%out%Build%kever%_ind_%ind%\WimImp.reg'
reg import "%out%Build%kever%_ind_%ind%\WimImp.reg"
powershell write-host -fore yellow Choiced Reg file was replaced Successfully
DEL /S /Q "%out%Build%kever%_ind_%ind%\WimImp.reg" > nul
reg unload HKLM\WimRegistry
dism /unmount-wim /mountdir:"%out%AIKMount" /commit
)

If exist "%out%AIKMount" RMDIR /S /Q "%out%AIKMount"
powershell write-host -fore cyan Install.wim was unmounted '!'
powershell write-host -fore green Close or Edit *supported* WIM','after this',' it can be restored:  
echo (After restoring, recommended to export for reduce)
pause
goto inf

:adpk
echo ----------Add-Package to install.wim-------------
set msu=
:pdex
if "%Fullpath%"=="" goto msu
set ind=
set /p "ind=Enter index of install.wim, Empy to Back: "
if "%ind%"=="" goto echo Not Entered Value & goto pdex
if %ind% equ +%ind% (
set ind=%ind%
) else (
echo %ind% is NOT a digit.
    goto pdex
)

dism /Get-ImageInfo /ImageFile:"%Fullpath%\sources\Install.wim" /Index:%ind% >nul 2>&1
if %errorlevel% equ 0 (
    If not exist "%out%AIKMount" mkdir "%out%AIKMount"
    dism /mount-wim /wimfile:"%Fullpath%\sources\Install.wim" /index:%ind% /mountdir:"%out%AIKMount"
) else (
    powershell write-host -fore red Entered Index':'%ind% does not exist in the specified image file.
    echo To enter other Index
    pause
    goto pdex
)

dism /get-wiminfo /wimfile:"%Fullpath%\sources\install.wim" /Index:%ind%
powershell write-host -fore cyan Install.wim index':'%ind% was mounted in %out%AIKMount '!'
If "%othi%"=="1" goto msu
:cmsu
echo.
SET "othi=0"
SET "bothi=0"
SET choice=
if "%msu%"=="" powershell write-host -fore darkyellow NOT Selected Packages
if not "%msu%"=="" powershell write-host -fore yellow Selected Packages:%msu%

@echo S(Save),D(Discard Updates),L(List Updates),P(Add/fix packages),R(Remove packs),C(Add capab),U(Remove capab),
@echo G(Modify UI),T(Add unattend),I(Add selected packages to index),B(Add selected packages to boot.wim),Empty to Back:
SET /p choice=Pls, enter S/D/L/P/R/C/U/G/T/I/B:
IF /i '%choice%'=='S' goto smsu
IF /i '%choice%'=='D' goto dmsu
IF /i '%choice%'=='L' goto list
IF /i '%choice%'=='P' goto msu
IF /i '%choice%'=='R' goto rsu
IF /i '%choice%'=='C' goto cap
IF /i '%choice%'=='U' goto rcu
IF /i '%choice%'=='G' goto mui
IF /i '%choice%'=='T' goto uat
IF /i '%choice%'=='' goto mount
IF /i '%choice%'=='I' SET "othi=1" & goto smsu
IF /i '%choice%'=='B' SET "bothi=1" & SET "othi=1" & goto smsu
goto cmsu
:::::::::::::::::::::
:uat
echo.
powershell write-host -fore darkyellow Choose an Unattend XML to apply:
pause
set xmf=
for /f "delims=" %%i in ('powershell -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; $f = New-Object System.Windows.Forms.OpenFileDialog; $f.Filter = 'Unattend XML (*.xml)|*.xml|All Files (*.*)|*.*'; if($f.ShowDialog() -eq 'OK') { $f.FileName }"') do set xmf=%%i
IF NOT DEFINED xmf (
    ECHO NOT Chosen Unattend XML & goto cmsu
) ELSE (
    :: Run the inline validation script. Returns Exit Code 0 on success, and Exit Code 1 on error.
    powershell -ExecutionPolicy Bypass -Command "try { [xml]$x = Get-Content '%xmf%' -ErrorAction Stop; if ($x.unattend.settings.pass -contains 'offlineServicing') { Write-Host 'SUCCESS: XML is valid and ready for DISM /Apply-Unattend.' -ForegroundColor Green } else { Write-Warning 'DISM /Apply-Unattend will FAIL! Missing offlineServicing pass.'; [System.Environment]::Exit(1) } } catch { Write-Warning 'XML Syntax Error: $_'; [System.Environment]::Exit(1) }"

    :: DISM runs ONLY if the validation block above finishes successfully (ErrorLevel is 0)
    if not errorlevel 1 (
    pause
        DISM.exe /Image:"%out%AIKMount" /Apply-Unattend:"%xmf%"
    ) else (
        @powershell -Command "Write-Host 'DISM execution skipped due to XML validation failure.' -ForegroundColor Red"
    )
)
goto cmsu

:cap
set csu=
:caps
if not "%csu%"=="" goto capn
if "%csu%"=="" powershell write-host -fore yellow Pls, Choose Capabilities folder for fixed updates & pause
set "psCommand="(new-object -com shell.application).browseforfolder(0,'Select File',0,17).self.path""
for /f "usebackq delims=" %%I in (`powershell %psCommand%`) do set "csu=%%I"
IF NOT DEFINED csu (
powershell write-host -fore cyan NOT Choiced Capabilities source Dir & goto cmsu
)
:capn
dism /Image:"%out%AIKMount" /Get-Capabilities /Format:Table
powershell write-host -fore darkyellow Source:%csu%
set capi=
set /p "capi=Enter Name of Capability(empty to menu): "
If "%capi%"=="" powershell write-host -fore cyan Not entered Name & goto cmsu

dism /Image:"%out%AIKMount" /Add-Capability /CapabilityName:%capi% /Source:%csu% /LimitAccess
pause
goto caps
:::::::::::::::::::::
:rcu
dism /Image:"%out%AIKMount" /Get-Capabilities /Format:Table
set remc=
set /p "remc=Enter Name of Capability to Remove (empty to menu): "
If "%remc%"=="" powershell write-host -fore cyan Not entered Name & goto cmsu
dism /Image:"%out%AIKMount" /Remove-Capability /CapabilityName:%remc%
pause
goto rcu
::::::::::::::::::::::
:rsu
Dism /Get-Packages /Image:"%out%AIKMount" /Format:Table
set remi=
set /p "remi=Enter Name of Package to Remove (empty to menu): "
If "%remi%"=="" powershell write-host -fore cyan Not entered Name & goto cmsu
dism /image:"%out%AIKMount" /remove-package /packagename:%remi%
pause
goto rsu
:mui
set mud=
set /p "mud=Enter LangDef(ru-RU,en-US): "
If "%mud%"=="" powershell write-host -fore cyan Not entered LangDef & goto cmsu
Dism /Image:"%out%AIKMount" /Set-AllIntl:%mud%
Dism /Image:"%out%AIKMount" /Set-UILang:%mud%
Dism /image:"%out%AIKMount" /gen-langINI /distribution:"%Fullpath%"
xcopy /S /-I /Q /Y "%Fullpath%\sources\lang.ini" "%out%AIKMount\boot\sources\lang.ini"
powershell write-host -fore darkyellow The changes will take after Save
goto cmsu
:list
powershell write-host -fore darkgray Pls, wait for listing...
Dism /Get-Packages /Image:"%out%AIKMount" /Format:Table
pause
goto cmsu
:msu
If "%othi%"=="1" if not "%msu%"=="" goto omsu
powershell write-host -fore yellow Pls',' Choose UpdPackages folder for update
set msu=
set "psCommand="(new-object -com shell.application).browseforfolder(0,'Select File',0,17).self.path""
for /f "usebackq delims=" %%I in (`powershell %psCommand%`) do set "msu=%%I"
IF NOT DEFINED msu (
powershell write-host -fore cyan NOT Choiced UpdPackages Dir to import & goto cmsu
:dmsu
dism /unmount-wim /mountdir:"%out%AIKMount" /discard
goto ufin
)
:omsu
SET "othi="
powershell write-host -fore yellow Choiced UpdPakage folder %msu%',' Pls wait...

:::::::::Y/n:::::::::
:prompt
set "ans="
set /p "ans=Do you want fix renaming UpdPakage files? [N/y] (Default is N): "
if "%ans%"=="" set "ans=N"
if /i "%ans%"=="Y" goto say_yes
if /i "%ans%"=="N" goto say_no
goto prompt
:say_yes
rem endlocal
:::::::::::::::::::::::::::::::Rename cab::::::::::::::::::::::
setlocal enabledelayedexpansion

echo --------------------------------------------------

set "TEMP_DIR=%TEMP%\cab_extract_tmp"
if not exist "%TEMP_DIR%" mkdir "%TEMP_DIR%"

for %%F in (%msu%\*.cab) do (
    set "CAB_NAME=%%F"
    
    :: Extract update.mum to the temporary folder
    expand "%%F" -f:update.mum "%TEMP_DIR%" >nul 2>&1
    
    if exist "%TEMP_DIR%\update.mum" (
        :: Extract the token reliably using a background PowerShell execution
for /f "usebackq tokens=*" %%A in (`powershell -Command "[xml]$xml = Get-Content '%TEMP_DIR%\update.mum' -Raw; $xml.assembly.assemblyIdentity.publicKeyToken" 2^>nul`) do set "TOKEN=%%A"
for /f "usebackq tokens=*" %%A in (`powershell -NoProfile -Command "[xml]$xml = Get-Content '%TEMP_DIR%\update.mum' -Raw; $xml.assembly.assemblyIdentity.name" 2^>nul`) do set "ASSEMBLY_NAME=%%A"
for /f "usebackq tokens=*" %%A in (`powershell -NoProfile -Command "[xml]$xml = Get-Content '%TEMP_DIR%\update.mum' -Raw; $xml.assembly.assemblyIdentity.processorArchitecture" 2^>nul`) do set "PROC_Arch=%%A"
        
        
        
    echo ==============================================
    echo Renamed:
    echo !ASSEMBLY_NAME!~!TOKEN!~!PROC_Arch!~~ 
rem    echo ==============================================
  powershell -NoProfile -Command "[Console]::OutputEncoding = [System.Text.Encoding]::UTF8; Rename-Item -Path '!CAB_NAME!' -NewName '!ASSEMBLY_NAME!~!TOKEN!~!PROC_Arch!~~.cab'"

        
        del "%TEMP_DIR%\update.mum" >nul 2>&1
        set "TOKEN="
        set "ASSEMBLY_NAME="
        set "PROC_Arch="
     
    )
)

rmdir "%TEMP_DIR%" >nul 2>&1
echo --------------------------------------------------
echo Process completed, Pls wait... 
:::::::::::::::::::::::::::End Rename cab::::::::::::::::::::::
echo UpdPakage files were successfully fixed by own CAB assembly identifier.
:iwcm
SET choice=
SET /p "choice=Enter(cont.)/B(back to Menu): "
IF /i '%choice%'=='B' goto cmsu
IF /i '%choice%'=='' goto iwm
goto iwcm
:iwm
:say_no
if "%Fullpath%"=="" goto inf
:::::::::end_Y/n:::::::::
echo Process started, Pls wait...
setlocal enabledelayedexpansion
powershell -NoLogo -NoProfile ^
  "$acl = New-Object System.Security.AccessControl.DirectorySecurity;" ^
  "$acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule('Administrators','FullControl','ContainerInherit,ObjectInherit','None','Allow')));" ^
  "Set-Acl '%out%AIKMount' $acl"
set /a suc=0
set /a proc=0
set /a sumf=0
:: Loop through all .cab and .msu files
for %%U in ("%msu%\*.cab" "%msu%\*.msu") do (
    if exist "%%~U" (
        echo.----------^>^>
powershell write-host -fore darkgreen [INFO] Adding update: %%~nxU
        set /a proc=proc+1
        dism /image:"%out%AIKMount" /add-package /packagepath:"%%~U"
        if !errorlevel! neq 0 (
         powershell write-host -fore red [ERROR] Failed to add %%~nxU
        ) else (
                set /a suc=suc+1
powershell write-host -fore magenta [OK] Successfully Added %%~nxU
        )
        echo End processed %%~nxU
        echo.
    )
)
if %proc% EQU 0 powershell write-host -fore darkyellow "Selected Packages Dir NOT contains Updates to import" & goto cmsu
set /a sumf=proc-suc
echo.......................................................
powershell write-host -fore magenta 'Added successfully %suc%' -nonewline; write-host -fore red ',' failed %sumf% -nonewline; write-host -fore darkgreen ','of all %proc% updates processed.
endlocal
goto cmsu
:smsu
    dism /unmount-wim /mountdir:"%out%AIKMount" /commit
powershell write-host -fore magenta Changes saved '!'
dism /get-wiminfo /wimfile:"%Fullpath%\sources\install.wim" /Index:%ind%
:ufin
If exist "%out%AIKMount" RMDIR /S /Q "%out%AIKMount"
powershell write-host -fore cyan Install.wim was unmounted '!'
If "%othi%"=="1" if not "%bothi%"=="1" goto pdex
If "%bothi%"=="1" if not "%msu%"=="" goto pdexr
goto inf

:adpkr
echo ----------Add-Package to boot.wim-------------
set msu=
:pdexr
set ind=
set /p "ind=Enter index of boot.wim: "
if "%ind%"=="" echo Not Entered Value & pause & goto pdexr
if %ind% equ +%ind% (
set ind=%ind%
) else (
echo %ind% is NOT a digit.
    goto pdexr
)

dism /Get-ImageInfo /ImageFile:"%Fullpath%\sources\boot.wim" /Index:%ind% >nul 2>&1
if %errorlevel% equ 0 (
    If not exist "%out%AIKMount" mkdir "%out%AIKMount"
    dism /mount-wim /wimfile:"%Fullpath%\sources\boot.wim" /index:%ind% /mountdir:"%out%AIKMount"
) else (
    powershell write-host -fore red Entered Index':'%ind% does not exist in the specified image file.
    echo To enter other Index
    pause
    goto pdexr
)

dism /get-wiminfo /wimfile:"%Fullpath%\sources\boot.wim" /Index:%ind%
powershell write-host -fore cyan boot.wim index':'%ind% was mounted in %out%AIKMount '!'
If "%othi%"=="1" goto msur
:cmsur
echo.
SET "othi=0"
SET choice=
if "%msu%"=="" powershell write-host -fore darkyellow NOT Selected Packages
if not "%msu%"=="" powershell write-host -fore yellow Selected Packs:%msu%

@echo S(Save),D(Discard Updates),L(List Updates),P(Add packages),R(Remove packages),
@echo G(Modify UI),I(Add selected packages to other index):
SET /p choice=Pls, enter S/D/L/P/R/G/I/B:
IF /i '%choice%'=='S' goto smsur
IF /i '%choice%'=='D' goto dmsur
IF /i '%choice%'=='L' goto listr
IF /i '%choice%'=='P' goto msur
IF /i '%choice%'=='R' goto rsur
IF /i '%choice%'=='G' goto muir
IF /i '%choice%'=='I' SET "othi=1" & goto smsur
goto cmsur
:rsur
Dism /Get-Packages /Image:"%out%AIKMount" /Format:Table
set remr=
set /p "remr=Enter Name of Package to Remove (empty to menu): "
If "%remr%"=="" powershell write-host -fore cyan Not entered Name & goto cmsur
dism /image:"%out%AIKMount" /remove-package /packagename:%remr%
goto rsur
:muir
set mudr=
set /p "mudr=Enter Default Name Lang like ru-RU (empty to menu): "
If "%mudr%"=="" echo Not entered LangDef & pause & goto cmsur
Dism /Image:"%out%AIKMount" /Set-AllIntl:%mudr%
Dism /Image:"%out%AIKMount" /Set-UILang:%mudr%
Dism /image:"%out%AIKMount" /gen-langINI /distribution:"%Fullpath%"
xcopy /S /-I /Q /Y "%Fullpath%\sources\lang.ini" "%out%AIKMount\boot\sources\lang.ini"
powershell write-host -fore darkyellow The changes will take after Save
goto cmsur
:listr
powershell write-host -fore darkgray Pls, wait for listing...
Dism /Get-Packages /Image:"%out%AIKMount" /Format:Table
pause
goto cmsur
:msur
If "%othi%"=="1" if not "%msu%"=="" goto omsur
powershell write-host -fore yellow Pls, Choose UpdPackages folder for update
pause
set msu=
set "psCommand="(new-object -com shell.application).browseforfolder(0,'Select File',0,17).self.path""
for /f "usebackq delims=" %%I in (`powershell %psCommand%`) do set "msu=%%I"
IF NOT DEFINED msu (
powershell write-host -fore darkyellow NOT Choiced UpdPackages Dir to import & goto cmsur
:dmsur
dism /unmount-wim /mountdir:"%out%AIKMount" /discard
goto ufinr
)
:omsur
SET "othi="
powershell write-host -fore yellow Choiced UpdPakages folder %msu%',' Pls wait...
setlocal enabledelayedexpansion
powershell -NoLogo -NoProfile ^
  "$acl = New-Object System.Security.AccessControl.DirectorySecurity;" ^
  "$acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule('Administrators','FullControl','ContainerInherit,ObjectInherit','None','Allow')));" ^
  "Set-Acl '%out%AIKMount' $acl"
set /a suc=0
set /a proc=0
set /a sumf=0
:: Loop through all .cab and .msu files
for %%U in ("%msu%\*.cab" "%msu%\*.msu") do (
    if exist "%%~U" (
        echo.----------^>^>
powershell write-host -fore darkgreen [INFO] Adding update: %%~nxU
        set /a proc=proc+1
        dism /image:"%out%AIKMount" /add-package /packagepath:"%%~U"
        if !errorlevel! neq 0 (
         powershell write-host -fore red [ERROR] Failed to add %%~nxU
        ) else (
                set /a suc=suc+1
powershell write-host -fore magenta [OK] Successfully Added %%~nxU
        )
        echo End processed %%~nxU
        echo.
    )
)
if %proc% EQU 0 powershell write-host -fore darkyellow "Selected Packages Dir NOT contains Updates to import" & goto cmsur
set /a sumf=proc-suc
echo.......................................................
powershell write-host -fore magenta 'Added successfully %suc%' -nonewline; write-host -fore red ',' failed %sumf% -nonewline; write-host -fore darkgreen ','of all %proc% updates processed.
endlocal
goto cmsur
:smsur
    dism /unmount-wim /mountdir:"%out%AIKMount" /commit
powershell write-host -fore magenta Changes saved '!'
dism /get-wiminfo /wimfile:"%Fullpath%\sources\boot.wim" /Index:%ind%
:ufinr
If exist "%out%AIKMount" RMDIR /S /Q "%out%AIKMount"
powershell write-host -fore cyan boot.wim was unmounted '!'
If "%othi%"=="1" goto pdexr
goto inf

:bpres
echo ----------Bypass-install requirements-------------
:bdex
set "TARGET=2"
set "FOUND="
for /f "tokens=1,2 delims=: " %%A in ('dism /get-wiminfo /wimfile:"%Fullpath%\sources\boot.wim" ^| findstr /i "Index"') do (
    if /i "%%A"=="Index" if "%%B"=="%TARGET%" set FOUND=1
)

if not defined FOUND (
    powershell -NoProfile -Command "Write-Host 'Does NOT contain Microsoft Windows Setup (Index 2) to bypass' -ForegroundColor DarkYellow"
    pause
    goto inf
) else (
    if not exist "%out%AIKMount" mkdir "%out%AIKMount"
    dism /mount-wim /wimfile:"%Fullpath%\sources\boot.wim" /index:%TARGET% /mountdir:"%out%AIKMount"
    powershell -NoProfile -Command "Write-Host 'boot.wim (Index %TARGET%) was mounted in %out%AIKMount !' -ForegroundColor Cyan"

    :: Grant permissions on SYSTEM and its .LOG1/.LOG2 files (works on all languages)
    takeown /f "%out%AIKMount\Windows\System32\config\system*" /a >nul 2>&1
    icacls "%out%AIKMount\Windows\System32\config\system*" /grant *S-1-5-32-544:F >nul 2>&1
    powershell -NoProfile -Command "Write-Host '.....................................' -ForegroundColor DarkGray"

    reg load HKLM\WimRegistry "%out%AIKMount\Windows\System32\config\system"
    if %errorLevel% neq 0 (
        powershell -NoProfile -Command "Write-Host 'ERROR: Failed to load WimRegistry!' -ForegroundColor Red"
        dism /unmount-wim /mountdir:"%out%AIKMount" /discard
        pause
        exit /b 1
    )
    powershell -NoProfile -Command "Write-Host 'Load WimRegistry' -ForegroundColor DarkGray"

    :: TPM / Hardware Requirement Bypasses (Note: NO \SYSTEM in the path!)
    reg add "HKLM\WimRegistry\Setup\LabConfig" /v "BypassTPMCheck" /t REG_DWORD /d 1 /f >nul && powershell -NoProfile -Command "Write-Host 'BypassTPMCheck' -ForegroundColor Green"
    reg add "HKLM\WimRegistry\Setup\LabConfig" /v "BypassSecureBootCheck" /t REG_DWORD /d 1 /f >nul && powershell -NoProfile -Command "Write-Host 'BypassSecureBootCheck' -ForegroundColor Green"
    reg add "HKLM\WimRegistry\Setup\LabConfig" /v "BypassRAMCheck" /t REG_DWORD /d 1 /f >nul && powershell -NoProfile -Command "Write-Host 'BypassRAMCheck' -ForegroundColor Green"
    reg add "HKLM\WimRegistry\Setup\LabConfig" /v "BypassCPUCheck" /t REG_DWORD /d 1 /f >nul && powershell -NoProfile -Command "Write-Host 'BypassCPUCheck' -ForegroundColor Green"
    reg add "HKLM\WimRegistry\Setup\LabConfig" /v "BypassDiskCheck" /t REG_DWORD /d 1 /f >nul && powershell -NoProfile -Command "Write-Host 'BypassDiskCheck' -ForegroundColor Green"
    reg add "HKLM\WimRegistry\Setup\LabConfig" /v "BypassStorageCheck" /t REG_DWORD /d 1 /f >nul && powershell -NoProfile -Command "Write-Host 'BypassStorageCheck' -ForegroundColor Green"

    reg unload HKLM\WimRegistry && powershell -NoProfile -Command "Write-Host 'Unload WimRegistry' -ForegroundColor DarkGray"
    powershell -NoProfile -Command "Write-Host 'Install requirements were bypassed.' -ForegroundColor Yellow"

    dism /unmount-wim /mountdir:"%out%AIKMount" /commit
)

)
If exist "%out%AIKMount" RMDIR /S /Q "%out%AIKMount"
powershell write-host -fore cyan boot.wim was unmounted '!'
goto inf

:bpnro
echo ----------Bypass-install account and Internet Requirement-------------
:ndex
set ind=
set /p "ind=Enter install index: "
if "%ind%"=="" echo Not Entered Value & pause & goto ndex
if %ind% equ +%ind% (
set ind=%ind%
) else (
echo %ind% is NOT a digit.
    goto ndex
)

If not exist "%out%AIKMount" mkdir "%out%AIKMount"
dism /mount-wim /wimfile:"%Fullpath%\sources\install.wim" /index:%ind% /mountdir:"%out%AIKMount"
if %errorLevel% neq 0 (
    powershell -NoProfile -Command "Write-Host 'ERROR: Failed to mount install.wim!' -ForegroundColor Red"
    pause
    exit /b 1
)
powershell -NoProfile -Command "Write-Host 'Install.wim was mounted in %out%AIKMount !' -ForegroundColor Cyan"

:: 1. Grant permissions on SOFTWARE and its .LOG1/.LOG2 files (works on all languages)
takeown /f "%out%AIKMount\Windows\System32\config\SOFTWARE*" /a >nul 2>&1
icacls "%out%AIKMount\Windows\System32\config\SOFTWARE*" /grant *S-1-5-32-544:F >nul 2>&1
powershell -NoProfile -Command "Write-Host '.....................................' -ForegroundColor DarkGray"

reg load HKLM\WimRegistry "%out%AIKMount\Windows\System32\config\SOFTWARE"
if %errorLevel% neq 0 (
    powershell -NoProfile -Command "Write-Host 'ERROR: Failed to load WimRegistry!' -ForegroundColor Red"
    dism /unmount-wim /mountdir:"%out%AIKMount" /discard
    pause
    exit /b 1
)
powershell -NoProfile -Command "Write-Host 'Load WimRegistry' -ForegroundColor DarkGray"

:: Universal OOBE Tweaks (Win10 22H2 + Win11 26H2)
reg add "HKLM\WimRegistry\Microsoft\Windows\CurrentVersion\OOBE" /v "BypassNRO" /t REG_DWORD /d 1 /f >nul && powershell -NoProfile -Command "Write-Host 'Bypass No Wi-Fi (Win11)' -ForegroundColor Green"
reg add "HKLM\WimRegistry\Microsoft\Windows\CurrentVersion\OOBE" /v "HideOnlineAccountScreens" /t REG_DWORD /d 1 /f >nul && powershell -NoProfile -Command "Write-Host 'Hide Online Account Screens (Win10/11)' -ForegroundColor Green"
reg add "HKLM\WimRegistry\Microsoft\Windows\CurrentVersion\OOBE" /v "PrivacyConsentStatus" /t REG_DWORD /d 1 /f >nul
reg add "HKLM\WimRegistry\Policies\Microsoft\Windows\OOBE" /v "DisablePrivacyExperience" /t REG_DWORD /d 1 /f >nul && powershell -NoProfile -Command "Write-Host 'Disable Privacy Experience (Win10/11)' -ForegroundColor Green"

:: Disable Automatic Windows Updates
reg add "HKLM\WimRegistry\Policies\Microsoft\Windows\WindowsUpdate\AU" /v "NoAutoUpdate" /t REG_DWORD /d 1 /f >nul && powershell -NoProfile -Command "Write-Host 'Bypass No AutoUpdate' -ForegroundColor Green"

reg unload HKLM\WimRegistry && powershell -NoProfile -Command "Write-Host 'Unload WimRegistry' -ForegroundColor DarkGray"

:: 2. Default User Hive Fix (Prevents OOBESETTINGS crash on Win10 19045.6456)
takeown /f "%out%AIKMount\Users\Default\NTUSER.DAT*" /a >nul 2>&1
icacls "%out%AIKMount\Users\Default\NTUSER.DAT*" /grant *S-1-5-32-544:F >nul 2>&1

reg load HKLM\WimDefault "%out%AIKMount\Users\Default\NTUSER.DAT"
if %errorLevel% equ 0 (
    reg add "HKLM\WimDefault\Software\Microsoft\Windows\CurrentVersion\Privacy" /v "TailoredExperiencesWithDiagnosticDataEnabled" /t REG_DWORD /d 0 /f >nul
    reg add "HKLM\WimDefault\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo" /v "Enabled" /t REG_DWORD /d 0 /f >nul
    reg add "HKLM\WimDefault\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy" /v "HasAccepted" /t REG_DWORD /d 0 /f >nul
    reg add "HKLM\WimDefault\Software\Microsoft\InputPersonalization" /v "RestrictImplicitInkCollection" /t REG_DWORD /d 1 /f >nul
    reg add "HKLM\WimDefault\Software\Microsoft\InputPersonalization" /v "RestrictImplicitTextCollection" /t REG_DWORD /d 1 /f >nul
    reg unload HKLM\WimDefault >nul
    powershell -NoProfile -Command "Write-Host 'OOBESETTINGS Default User Fix Applied (Win10)' -ForegroundColor Green"
)

:: 3. Inject Panther\unattend.xml (Bulletproof MSA & Privacy Skip for Win11 26H2 + Win10)
if not exist "%out%AIKMount\Windows\Panther" mkdir "%out%AIKMount\Windows\Panther"
(
echo ^<?xml version="1.0" encoding="utf-8"?^>
echo ^<unattend xmlns="urn:schemas-microsoft-com:unattend"^>
echo   ^<settings pass="oobeSystem"^>
echo     ^<component name="Microsoft-Windows-Shell-Setup" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS" xmlns:wcm="http://microsoft.com"^>
echo       ^<OOBE^>
echo         ^<HideOnlineAccountScreens^>true^</HideOnlineAccountScreens^>
echo         ^<HideEULAPage^>true^</HideEULAPage^>
echo         ^<HideOEMRegistrationScreen^>true^</HideOEMRegistrationScreen^>
echo         ^<ProtectYourPC^>3^</ProtectYourPC^>
echo       ^</OOBE^>
echo     ^</component^>
echo   ^</settings^>
echo ^</unattend^>
) > "%out%AIKMount\Windows\Panther\unattend.xml"
powershell -NoProfile -Command "Write-Host 'Injected Panther\unattend.xml' -ForegroundColor Green"

powershell -NoProfile -Command "Write-Host 'Installation tweaks were applied.' -ForegroundColor Yellow"
dism /unmount-wim /mountdir:"%out%AIKMount" /commit

If exist "%out%AIKMount" RMDIR /S /Q "%out%AIKMount"
powershell write-host -fore cyan boot.wim was unmounted '!'
goto inf

:mlpb
echo.
setlocal enabledelayedexpansion
:: Define the reusable PowerShell folder selection command
set "psCommand=(New-Object -ComObject Shell.Application).BrowseForFolder(0, 'Select Folder', 0, 17).Self.Path"

:: Set default output directory
if not defined out set "out=%~dp0"

:: 1. Select MAIN_DIR
set "MAIN_DIR=!Fullpath!"

:: 2. Select SEC_DIR
powershell write-host -fore darkyellow  Opening folder browser for Secondary ISO Distribution...
for /f "usebackq delims=" %%I in (`powershell -NoProfile -Command "%psCommand%"`) do set "SEC_DIR=%%I"

:: 3. Graphical input box for LANG
for /f "usebackq delims=" %%I in (`powershell -NoProfile -Command "Add-Type -AssemblyName Microsoft.VisualBasic; [Microsoft.VisualBasic.Interaction]::InputBox('Enter language code (ru, en, de) :', 'Language Secondary', 'bg')"`) do set "LANG=%%I"

:: 4. Graphical input box for BOOT_NAME_MAIN
for /f "usebackq delims=" %%I in (`powershell -NoProfile -Command "Add-Type -AssemblyName Microsoft.VisualBasic; [Microsoft.VisualBasic.Interaction]::InputBox('Enter Main Boot Menu Display Name:', 'Main Boot Name', 'Windows Setup Primary')"`) do set "BOOT_NAME_MAIN=%%I"

:: 5. Graphical input box for BOOT_NAME_SEC
for /f "usebackq delims=" %%I in (`powershell -NoProfile -Command "Add-Type -AssemblyName Microsoft.VisualBasic; [Microsoft.VisualBasic.Interaction]::InputBox('Enter Secondary Boot Menu Display Name:', 'Secondary Boot Name', 'Windows Setup Secondary')"`) do set "BOOT_NAME_SEC=%%I (!LANG!)"

:: Display results
cls
echo ===================================================
echo  SUCCESSFULLY SET VARIABLES:
echo ===================================================
echo MAIN_DIR        = !MAIN_DIR!
echo Second_DIR      = !SEC_DIR!
echo LANG_SEC        = !LANG!
echo BOOT_NAME_MAIN = !BOOT_NAME_MAIN!
echo BOOT_NAME_SEC  = !BOOT_NAME_SEC!
echo ===================================================

:esml
set "choice="
set /p "choice=Enter(cont.)/M(Menu): "
if /i "!choice!"=="M" goto inf
if /i "!choice!"=="" goto esmp
goto esml

:esmp
:: Automatically generate uppercase LANG_CODE and LANG_CULTURE
if /i "!LANG!"=="ru" ( set "LANG_CODE=RU" & set "LANG_CULTURE=ru-RU" )
if /i "!LANG!"=="bg" ( set "LANG_CODE=BG" & set "LANG_CULTURE=bg-BG" )
if /i "!LANG!"=="de" ( set "LANG_CODE=DE" & set "LANG_CULTURE=de-DE" )
if /i "!LANG!"=="fr" ( set "LANG_CODE=FR" & set "LANG_CULTURE=fr-FR" )
if /i "!LANG!"=="es" ( set "LANG_CODE=ES" & set "LANG_CULTURE=es-ES" )
if /i "!LANG!"=="en" ( set "LANG_CODE=EN" & set "LANG_CULTURE=en-US" )

set "SUFIX_SEC=(!LANG_CODE!)"

echo =======================================================
echo  STARTING AUTOMATED MULTI-BOOT ISO CREATION PROCESS
echo =======================================================
echo.

echo [0/5] Verifying OS Build Versions...
if /i "!MAIN_DIR!"=="!SEC_DIR!" (
    echo.
    echo ERROR: MAIN_DIR AND SEC_DIR CANNOT BE THE SAME!
    pause
    goto inf
)

if not exist "!MAIN_DIR!\sources\install.wim" (
    echo ERROR: Cannot find Main install.wim at !MAIN_DIR!\sources\install.wim
    pause
    goto inf
)
if not exist "!SEC_DIR!\sources\install.wim" (
    echo ERROR: Cannot find Secondary install.wim at !SEC_DIR!\sources\install.wim
    pause
    goto inf
)

:: Extract Version, ServicePack Build, and Architecture for Main Image
set "VER_MAIN="
set "UBR_MAIN="
set "ARCH_MAIN="

for /f "tokens=1,* delims=:" %%a in ('dism /English /Get-WimInfo /WimFile:"!MAIN_DIR!\sources\install.wim" /Index:1 ^| findstr /C:"Version :"') do set "VER_MAIN=%%b"
for /f "tokens=1,* delims=:" %%a in ('dism /English /Get-WimInfo /WimFile:"!MAIN_DIR!\sources\install.wim" /Index:1 ^| findstr /C:"ServicePack Build :"') do set "UBR_MAIN=%%b"
for /f "tokens=1,* delims=:" %%a in ('dism /English /Get-WimInfo /WimFile:"!MAIN_DIR!\sources\install.wim" /Index:1 ^| findstr /I /C:"Architecture :"') do set "ARCH_MAIN=%%b"

:: Extract Version, ServicePack Build, and Architecture for Secondary Image
set "VER_SEC="
set "UBR_SEC="
set "ARCH_SEC="

for /f "tokens=1,* delims=:" %%a in ('dism /English /Get-WimInfo /WimFile:"!SEC_DIR!\sources\install.wim" /Index:1 ^| findstr /C:"Version :"') do set "VER_SEC=%%b"
for /f "tokens=1,* delims=:" %%a in ('dism /English /Get-WimInfo /WimFile:"!SEC_DIR!\sources\install.wim" /Index:1 ^| findstr /C:"ServicePack Build :"') do set "UBR_SEC=%%b"
for /f "tokens=1,* delims=:" %%a in ('dism /English /Get-WimInfo /WimFile:"!SEC_DIR!\sources\install.wim" /Index:1 ^| findstr /I /C:"Architecture :"') do set "ARCH_SEC=%%b"

:: Trim spaces from extracted variables
for %%v in (VER_MAIN UBR_MAIN ARCH_MAIN VER_SEC UBR_SEC ARCH_SEC) do (
    if defined %%v (
        for /f "tokens=*" %%a in ("!%%v!") do set "%%v=%%a"
    )
)

:: Validate extraction
if "!VER_MAIN!"=="" (
    echo ERROR: Failed to extract build information from Main install.wim!
    pause
    goto inf
)
if "!ARCH_MAIN!"=="" (
    echo ERROR: Failed to extract architecture from Main install.wim!
    pause
    goto inf
)
if "!VER_SEC!"=="" (
    echo ERROR: Failed to extract build information from Secondary install.wim!
    pause
    goto inf
)
if "!ARCH_SEC!"=="" (
    echo ERROR: Failed to extract architecture from Secondary install.wim!
    pause
    goto inf
)

set "BUILD_MAIN=!VER_MAIN!.!UBR_MAIN!"
set "BUILD_SEC=!VER_SEC!.!UBR_SEC!"

echo Main WIM Build:          !BUILD_MAIN! (!ARCH_MAIN!)
echo Secondary WIM Build:     !BUILD_SEC! (!ARCH_SEC!)

:: Validate Architecture Match
if /i not "!ARCH_MAIN!"=="!ARCH_SEC!" (
    echo.
    echo =======================================================
    echo  CRITICAL ERROR: ARCHITECTURE MISMATCH DETECTED!
    echo =======================================================
    pause
    goto inf
)

if not "!BUILD_MAIN!"=="!BUILD_SEC!" (
    echo.
    echo =======================================================
    echo  CRITICAL ERROR: BUILD MISMATCH DETECTED!
    echo =======================================================
    pause
    goto inf
)

echo SUCCESS: Versions match. Proceeding with creation...
set "OUTPUT_ISO=!out!Win_!BUILD_MAIN!_Dual_!LANG!.iso"

echo.
echo [1/5] Preparing boot.wim environments and language resources...

if exist "!MAIN_DIR!\sources\boot.wim" (
    echo Original boot.wim found. Renaming to boot-main.wim...
    copy "!MAIN_DIR!\sources\boot.wim" "!MAIN_DIR!\sources\boot-main.wim" /Y >nul
    del "!MAIN_DIR!\sources\boot.wim" /Q
) else if exist "!MAIN_DIR!\sources\boot-main.wim" (
    echo boot-main.wim already exists. Skipping Main boot setup.
) else (
    echo ERROR: Cannot find any Main boot file!
    pause
    goto inf
)

if exist "!SEC_DIR!\sources\boot.wim" (
    echo Copying Secondary boot.wim as boot-sec.wim...
    copy "!SEC_DIR!\sources\boot.wim" "!MAIN_DIR!\sources\boot-sec.wim" /Y >nul
) else if exist "!MAIN_DIR!\sources\boot-sec.wim" (
    echo boot-sec.wim already exists in the main folder. Skipping Secondary boot setup.
) else (
    echo ERROR: Cannot find Secondary boot.wim source!
    pause
    goto inf
)

echo Copying Setup language resources to prevent media driver errors...
if exist "!SEC_DIR!\sources\!LANG_CULTURE!" (
    echo Copying !LANG_CULTURE! MUI folder...
    xcopy "!SEC_DIR!\sources\!LANG_CULTURE!" "!MAIN_DIR!\sources\!LANG_CULTURE!\" /E /I /H /Y >nul
)
if exist "!SEC_DIR!\sources\license" (
    echo Copying Secondary license files...
    xcopy "!SEC_DIR!\sources\license" "!MAIN_DIR!\sources\license\" /E /I /H /Y >nul
)

:: Generate a fresh, combined dual-language lang.ini file
echo Generating multi-language lang.ini...
if exist "!MAIN_DIR!\sources\lang.ini" del "!MAIN_DIR!\sources\lang.ini" /Q >nul
(
echo [Available Cultures]
echo !LANG_CULTURE! = 0
echo en-US = 1
echo.
echo [Fallback Languages]
echo !LANG_CULTURE! = en-US
) > "!MAIN_DIR!\sources\lang.ini"

echo.
echo [2/5] Exporting ALL Secondary indexes into Main install.wim...

:: Prompt user for install.wim backup choice using a reliable PowerShell GUI dialog box
for /f "delims=" %%A in ('powershell -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; $result = [System.Windows.Forms.MessageBox]::Show('Do you want to backup install.wim before modifying it and restore it after ISO creation?', 'Backup install.wim?', [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question); if ($result -eq 'Yes') { Write-Output '1' } else { Write-Output '0' }"') do set "BACKUP_WIM=%%A"

:: Clean up any potential whitespace in the variable
if defined BACKUP_WIM for /f "tokens=*" %%X in ("!BACKUP_WIM!") do set "BACKUP_WIM=%%X"

if "!BACKUP_WIM!"=="1" (
    echo.
    echo [+] Backing up original install.wim...
    if exist "!MAIN_DIR!\sources\install.wim" (
        if not exist "!SEC_DIR!\install.wim.bak" (
            copy /y "!MAIN_DIR!\sources\install.wim" "!SEC_DIR!\install.wim.bak" >nul
        )
    )
) else (
    echo.
    echo [*] Skipping install.wim backup.
)

echo.
echo [2/5] Exporting ALL Secondary indexes into Main install.wim...

echo.
echo [2/5] Exporting ALL Secondary indexes into Main install.wim...

echo [2/5] Exporting ALL Secondary indexes into Main install.wim...
:: (your existing index export code goes here)

set "IMG_COUNT=0"
for /f "tokens=2 delims=:" %%A in ('dism /English /Get-WimInfo /WimFile:"!SEC_DIR!\sources\install.wim" ^| findstr /I "Index"') do (
    set /a IMG_COUNT+=1
)

echo Found !IMG_COUNT! image(s) in secondary install.wim.

for /L %%i in (1,1,!IMG_COUNT!) do (
    set "WIM_NAME="
    
    for /f "tokens=1,* delims=:" %%M in ('dism /English /Get-WimInfo /WimFile:"!SEC_DIR!\sources\install.wim" /Index:%%i ^| findstr /I /C:"Name :"') do (
        set "WIM_NAME=%%N"
    )
    
    if defined WIM_NAME (
        for /f "tokens=*" %%X in ("!WIM_NAME!") do set "WIM_NAME=%%X"
        set "DEST_NAME=!WIM_NAME! !SUFIX_SEC!"
        
        dism /English /Get-WimInfo /WimFile:"!MAIN_DIR!\sources\install.wim" | findstr /C:"!DEST_NAME!" >nul
        if !errorlevel! equ 0 (
            echo Index %%i [!DEST_NAME!] is already inside install.wim. Skipping.
        ) else (
            echo Exporting index %%i: !DEST_NAME!...
            dism /Export-Image /SourceImageFile:"!SEC_DIR!\sources\install.wim" /SourceIndex:%%i /DestinationImageFile:"!MAIN_DIR!\sources\install.wim" /DestinationName:"!DEST_NAME!"
            
            set "NEW_INDEX=0"
            for /f "tokens=2 delims=:" %%K in ('dism /English /Get-WimInfo /WimFile:"!MAIN_DIR!\sources\install.wim" ^| findstr /I "Index"') do (
                set "NEW_INDEX=%%K"
            )
            for /f "tokens=*" %%K in ("!NEW_INDEX!") do set "NEW_INDEX=%%K"

            echo Setting target internal image properties for index !NEW_INDEX!...
            dism /Set-ImageProperties /File:"!MAIN_DIR!\sources\install.wim" /Index:!NEW_INDEX! /Name:"!DEST_NAME!" /Description:"!DEST_NAME!" >nul
        )
    )
)

echo.
echo [3/5] Configuring Legacy BIOS BCD menu...
set "BCD_BIOS=!MAIN_DIR!\boot\bcd"

:: Release registry locks & clear file attributes on BIOS BCD
reg unload HKLM\BCD00000000 >nul 2>&1
attrib -h -s -r "!MAIN_DIR!\boot\bcd*" /s /d >nul 2>&1

:: Backup BIOS BCD if backup does not already exist
if exist "!BCD_BIOS!" (
    if not exist "!BCD_BIOS!.bak" (
        echo Backing up BIOS BCD to bcd.bak...
        copy /y "!BCD_BIOS!" "!BCD_BIOS!.bak" >nul
    )
)

for /f "tokens=2 delims={}" %%g in ('bcdedit /store "!BCD_BIOS!" /enum OSLOADER ^| findstr "{"') do (
    if /i not "%%g"=="ramdiskoptions" bcdedit /store "!BCD_BIOS!" /delete {%%g} /f >nul 2>&1
)

bcdedit /store "!BCD_BIOS!" /create {ramdiskoptions} >nul 2>&1
bcdedit /store "!BCD_BIOS!" /set {ramdiskoptions} ramdisksdidevice boot >nul
bcdedit /store "!BCD_BIOS!" /set {ramdiskoptions} ramdisksdipath \boot\boot.sdi >nul

for /f "tokens=2 delims={}" %%a in ('bcdedit /store "!BCD_BIOS!" /create /d "!BOOT_NAME_MAIN!" /application osloader') do set "GUID_MAIN=%%a"
bcdedit /store "!BCD_BIOS!" /set {!GUID_MAIN!} device ramdisk=[boot]\sources\boot-main.wim,{ramdiskoptions} >nul
bcdedit /store "!BCD_BIOS!" /set {!GUID_MAIN!} osdevice ramdisk=[boot]\sources\boot-main.wim,{ramdiskoptions} >nul
bcdedit /store "!BCD_BIOS!" /set {!GUID_MAIN!} path \windows\system32\boot\winload.exe >nul
bcdedit /store "!BCD_BIOS!" /set {!GUID_MAIN!} systemroot \windows >nul
bcdedit /store "!BCD_BIOS!" /set {!GUID_MAIN!} winpe yes >nul
bcdedit /store "!BCD_BIOS!" /set {!GUID_MAIN!} detecthal yes >nul
bcdedit /store "!BCD_BIOS!" /displayorder {!GUID_MAIN!} /addlast >nul

for /f "tokens=2 delims={}" %%a in ('bcdedit /store "!BCD_BIOS!" /create /d "!BOOT_NAME_SEC!" /application osloader') do set "GUID_SEC=%%a"
bcdedit /store "!BCD_BIOS!" /set {!GUID_SEC!} device ramdisk=[boot]\sources\boot-sec.wim,{ramdiskoptions} >nul
bcdedit /store "!BCD_BIOS!" /set {!GUID_SEC!} osdevice ramdisk=[boot]\sources\boot-sec.wim,{ramdiskoptions} >nul
bcdedit /store "!BCD_BIOS!" /set {!GUID_SEC!} path \windows\system32\boot\winload.exe >nul
bcdedit /store "!BCD_BIOS!" /set {!GUID_SEC!} systemroot \windows >nul
bcdedit /store "!BCD_BIOS!" /set {!GUID_SEC!} winpe yes >nul
bcdedit /store "!BCD_BIOS!" /set {!GUID_SEC!} detecthal yes >nul
bcdedit /store "!BCD_BIOS!" /displayorder {!GUID_SEC!} /addlast >nul

:: Explicitly configure Boot Manager parameters to suppress 30s timeout fallback
bcdedit /store "!BCD_BIOS!" /set {bootmgr} default {!GUID_MAIN!} >nul
bcdedit /store "!BCD_BIOS!" /set {bootmgr} displaybootmenu yes >nul
bcdedit /store "!BCD_BIOS!" /set {bootmgr} timeout 0 >nul

echo Legacy BIOS menu configured successfully.

echo.
echo [4/5] Configuring UEFI BCD menu...
set "BCD_UEFI=!MAIN_DIR!\efi\microsoft\boot\bcd"

:: Release registry locks & clear file attributes on UEFI BCD
reg unload HKLM\BCD00000000 >nul 2>&1
attrib -h -s -r "!MAIN_DIR!\efi\microsoft\boot\bcd*" /s /d >nul 2>&1

:: Backup UEFI BCD if backup does not already exist
if exist "!BCD_UEFI!" (
    if not exist "!BCD_UEFI!.bak" (
        echo Backing up UEFI BCD to bcd.bak...
        copy /y "!BCD_UEFI!" "!BCD_UEFI!.bak" >nul
    )
)

for /f "tokens=2 delims={}" %%g in ('bcdedit /store "!BCD_UEFI!" /enum OSLOADER ^| findstr "{"') do (
    if /i not "%%g"=="ramdiskoptions" bcdedit /store "!BCD_UEFI!" /delete {%%g} /f >nul 2>&1
)

bcdedit /store "!BCD_UEFI!" /create {ramdiskoptions} >nul 2>&1
bcdedit /store "!BCD_UEFI!" /set {ramdiskoptions} ramdisksdidevice boot >nul
bcdedit /store "!BCD_UEFI!" /set {ramdiskoptions} ramdisksdipath \boot\boot.sdi >nul

for /f "tokens=2 delims={}" %%a in ('bcdedit /store "!BCD_UEFI!" /create /d "!BOOT_NAME_MAIN!" /application osloader') do set "GUID_MAIN_U=%%a"
bcdedit /store "!BCD_UEFI!" /set {!GUID_MAIN_U!} device ramdisk=[boot]\sources\boot-main.wim,{ramdiskoptions} >nul
bcdedit /store "!BCD_UEFI!" /set {!GUID_MAIN_U!} osdevice ramdisk=[boot]\sources\boot-main.wim,{ramdiskoptions} >nul
bcdedit /store "!BCD_UEFI!" /set {!GUID_MAIN_U!} path \windows\system32\winload.efi >nul
bcdedit /store "!BCD_UEFI!" /set {!GUID_MAIN_U!} systemroot \windows >nul
bcdedit /store "!BCD_UEFI!" /set {!GUID_MAIN_U!} winpe yes >nul
bcdedit /store "!BCD_UEFI!" /set {!GUID_MAIN_U!} detecthal yes >nul
bcdedit /store "!BCD_UEFI!" /displayorder {!GUID_MAIN_U!} /addlast >nul

for /f "tokens=2 delims={}" %%a in ('bcdedit /store "!BCD_UEFI!" /create /d "!BOOT_NAME_SEC!" /application osloader') do set "GUID_SEC_U=%%a"
bcdedit /store "!BCD_UEFI!" /set {!GUID_SEC_U!} device ramdisk=[boot]\sources\boot-sec.wim,{ramdiskoptions} >nul
bcdedit /store "!BCD_UEFI!" /set {!GUID_SEC_U!} osdevice ramdisk=[boot]\sources\boot-sec.wim,{ramdiskoptions} >nul
bcdedit /store "!BCD_UEFI!" /set {!GUID_SEC_U!} path \windows\system32\winload.efi >nul
bcdedit /store "!BCD_UEFI!" /set {!GUID_SEC_U!} systemroot \windows >nul
bcdedit /store "!BCD_UEFI!" /set {!GUID_SEC_U!} winpe yes >nul
bcdedit /store "!BCD_UEFI!" /set {!GUID_SEC_U!} detecthal yes >nul
bcdedit /store "!BCD_UEFI!" /displayorder {!GUID_SEC_U!} /addlast >nul

:: Explicitly configure Boot Manager parameters to suppress 30s timeout fallback
bcdedit /store "!BCD_UEFI!" /set {bootmgr} default {!GUID_MAIN_U!} >nul
bcdedit /store "!BCD_UEFI!" /set {bootmgr} displaybootmenu yes >nul
bcdedit /store "!BCD_UEFI!" /set {bootmgr} timeout 0 >nul

echo UEFI menu configured successfully.

:: Delete transient lock/journal files before passing directory to Oscdimg
del /f /q /a "!MAIN_DIR!\boot\bcd.LOG*" >nul 2>&1
del /f /q /a "!MAIN_DIR!\efi\microsoft\boot\bcd.LOG*" >nul 2>&1

echo.
echo [5/5] Packaging files into a dual bootable ISO image...

if exist "%Fullpath%\autounattend.xml" ( set "duat=1" & goto pars )
:isod
set "OSCDIMG_EXE=%~dp0oscdimg.exe"
if not exist "!OSCDIMG_EXE!" (
    if exist "%ProgramFiles(x86)%\Windows Kits\10\Assessment and Deployment Kit\Deployment Tools\amd64\Oscdimg\oscdimg.exe" (
        set "OSCDIMG_EXE=%ProgramFiles(x86)%\Windows Kits\10\Assessment and Deployment Kit\Deployment Tools\amd64\Oscdimg\oscdimg.exe"
    ) else (
        powershell -Command "Write-Host 'Oscdimg missing. Attempting download...' -ForegroundColor DarkYellow"
        powershell -Command "Start-BitsTransfer -Source 'https://msdl.microsoft.com/download/symbols/oscdimg.exe/688CABB065000/oscdimg.exe' -Destination '%~dp0'"
    )
)

if not exist "!OSCDIMG_EXE!" (
    echo ERROR: Oscdimg.exe could not be found or downloaded.
    pause
    goto inf
)

:: Run ISO creation

if exist "!OUTPUT_ISO!" set "OUTPUT_ISO=!out!Win_!BUILD_MAIN!_Dual_!LANG!_New.iso"
"!OSCDIMG_EXE!" -bootdata:2#p0,e,b"!MAIN_DIR!\boot\etfsboot.com"#pEF,e,b"!MAIN_DIR!\efi\microsoft\boot\efisys.bin" -o -h -m -u2 -udfver102 "!MAIN_DIR!" "!OUTPUT_ISO!"

if errorlevel 1 (
    echo ERROR: Failed to create ISO image!
    pause
    goto rest
)

echo =======================================================
echo  SUCCESS! ALL STEPS COMPLETED.
powershell -Command "Write-Host 'Your ISO is ready at: !OUTPUT_ISO!' -ForegroundColor Yellow"
echo =======================================================

:rest
echo Restoring original boot files, BCD stores, and cleaning up temporary files...
reg unload HKLM\BCD00000000 >nul 2>&1

:: Restore BIOS BCD
if exist "!MAIN_DIR!\boot\bcd.bak" (
    move /y "!MAIN_DIR!\boot\bcd.bak" "!MAIN_DIR!\boot\bcd" >nul
)

:: Restore UEFI BCD
if exist "!MAIN_DIR!\efi\microsoft\boot\bcd.bak" (
    move /y "!MAIN_DIR!\efi\microsoft\boot\bcd.bak" "!MAIN_DIR!\efi\microsoft\boot\bcd" >nul
)

:: Restore original install.wim if backup was enabled
if "!BACKUP_WIM!"=="1" (
    if exist "!SEC_DIR!\install.wim.bak" (
        echo Restoring original install.wim...
        move /y "!SEC_DIR!\install.wim.bak" "!MAIN_DIR!\sources\install.wim" >nul
    )
)

:: Clean up transient BCD log files created by BCDEdit operations
del /f /q /a "!MAIN_DIR!\boot\bcd.LOG*" >nul 2>&1
del /f /q /a "!MAIN_DIR!\efi\microsoft\boot\bcd.LOG*" >nul 2>&1

:: Restore original boot.wim and remove added setup assets
if exist "!MAIN_DIR!\sources\boot-main.wim" move /Y "!MAIN_DIR!\sources\boot-main.wim" "!MAIN_DIR!\sources\boot.wim" >nul
if exist "!MAIN_DIR!\sources\boot-sec.wim" del /Q "!MAIN_DIR!\sources\boot-sec.wim" >nul
if exist "!MAIN_DIR!\sources\!LANG_CULTURE!" rd /s /q "!MAIN_DIR!\sources\!LANG_CULTURE!" >nul
echo.
pause
goto inf
