# Avvia il gioco su Windows, lo comanda da tastiera come farebbe una persona e fotografa lo schermo.
# pwsh tools/piattaforme/prova_windows.ps1 -Exe <AuroraSquadron.exe> -Foto <cartella>
param([string]$Exe, [string]$Foto)
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force $Foto | Out-Null
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class Tasti {
  [DllImport("user32.dll")] static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] static extern uint MapVirtualKey(uint code, uint type);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr w);
  public static void Premi(byte vk, int ms) {
    byte s = (byte)MapVirtualKey(vk, 0);
    keybd_event(vk, s, 0, UIntPtr.Zero); System.Threading.Thread.Sleep(ms); keybd_event(vk, s, 2, UIntPtr.Zero);
  }
}
'@
$dati = Join-Path $env:APPDATA 'AuroraSquadron'
$script:n = 0
$script:gioco = $null

function Avvia {
	$script:gioco = Start-Process $Exe -ArgumentList '--print-fps' -PassThru
	Start-Sleep 25
	[Tasti]::SetForegroundWindow($script:gioco.MainWindowHandle) | Out-Null
}
function Scatta([string]$nome) {
	if ($script:gioco.HasExited) { throw "Il gioco si è chiuso da solo (codice $($script:gioco.ExitCode)) prima di «$nome»" }
	$script:n++
	$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
	$im = New-Object System.Drawing.Bitmap $b.Width, $b.Height
	[System.Drawing.Graphics]::FromImage($im).CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
	$im.Save((Join-Path $Foto ('win_{0:00}_{1}.png' -f $script:n, $nome)))
	Write-Host "foto $nome  memoria $([int]($script:gioco.WorkingSet64 / 1MB)) MB"
}
function Chiudi { $script:gioco.CloseMainWindow() | Out-Null; if (-not $script:gioco.WaitForExit(15000)) { throw 'Il gioco non si chiude' } }

$INVIO = 0x0D; $ESC = 0x1B; $SINISTRA = 0x25; $SPAZIO = 0x20
Avvia; Scatta 'titolo'
[Tasti]::Premi($INVIO, 200); Start-Sleep 5; Scatta 'menu'
[Tasti]::Premi($INVIO, 200); Start-Sleep 6; Scatta 'hangar'
[Tasti]::Premi($INVIO, 200); Start-Sleep 25; Scatta 'volo'
[Tasti]::Premi($SINISTRA, 1500); [Tasti]::Premi($SPAZIO, 200); Start-Sleep 10; Scatta 'volo_comandi'
[Tasti]::Premi($ESC, 200); Start-Sleep 4; Scatta 'pausa'
Chiudi
Copy-Item (Join-Path $dati 'logs/godot.log') (Join-Path $Foto 'windows_1.log')
Avvia; Scatta 'secondo_avvio'
Chiudi
Copy-Item (Join-Path $dati 'logs/godot.log') (Join-Path $Foto 'windows_2.log')
Get-ChildItem $dati -Recurse -File | ForEach-Object { "$($_.Length) $($_.FullName.Replace($dati, ''))" }
# I computer di GitHub non hanno una scheda audio: il gioco lo segnala e continua senza suono.
$errori = Select-String -Path (Join-Path $Foto '*.log') -Pattern 'ERROR' | Where-Object { $_.Line -notmatch 'WASAPI|hr != \(\(HRESULT\)' }
if ($errori) { $errori | Select-Object -First 20 | Out-Host; throw 'Errori nel registro del gioco' }
Write-Host 'TUTTO BENE'
