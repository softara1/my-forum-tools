$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Text;using System.Runtime.InteropServices;using System.Collections.Generic;
public class U32{
 [DllImport("user32.dll")]public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")]public static extern void mouse_event(int f,int x,int y,int d,int e);
 [DllImport("user32.dll")]public static extern System.IntPtr GetForegroundWindow();
 [DllImport("user32.dll")]public static extern bool GetWindowRect(System.IntPtr h, out RECT r);
 [DllImport("user32.dll")]public static extern bool SetForegroundWindow(System.IntPtr h);
 [DllImport("user32.dll")]public static extern bool ShowWindow(System.IntPtr h, int c);
 [DllImport("user32.dll")]public static extern bool EnumWindows(EnumProc cb, System.IntPtr l);
 [DllImport("user32.dll")]public static extern int GetWindowText(System.IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")]public static extern bool IsWindowVisible(System.IntPtr h);
 public delegate bool EnumProc(System.IntPtr h, System.IntPtr l);
 public struct RECT{public int Left;public int Top;public int Right;public int Bottom;}
 public static System.IntPtr FindByTitle(string pat){
   System.IntPtr found=System.IntPtr.Zero;
   EnumWindows((h,l)=>{ if(!IsWindowVisible(h))return true; var sb=new StringBuilder(512); GetWindowText(h,sb,512); var t=sb.ToString(); if(t.Length>0 && System.Text.RegularExpressions.Regex.IsMatch(t,pat,System.Text.RegularExpressions.RegexOptions.IgnoreCase)){found=h;return false;} return true;},System.IntPtr.Zero);
   return found;
 }
}
"@
$out="$PWD\calibre-shots";New-Item -ItemType Directory -Force $out|Out-Null;Remove-Item "$out\*" -Force -ErrorAction SilentlyContinue
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Keys($s){[System.Windows.Forms.SendKeys]::SendWait($s);Start-Sleep 2}
function ClickAt($x,$y){[U32]::SetCursorPos($x,$y);Start-Sleep -Milliseconds 400;[U32]::mouse_event(2,0,0,0,0);Start-Sleep -Milliseconds 150;[U32]::mouse_event(4,0,0,0,0);Start-Sleep 2}
function HashCrop($x,$y,$w,$h){try{$b=New-Object Drawing.Bitmap $w,$h;$g=[Drawing.Graphics]::FromImage($b);$g.CopyFromScreen($x,$y,0,0,(New-Object Drawing.Size($w,$h)));$ms=New-Object IO.MemoryStream;$b.Save($ms,[Drawing.Imaging.ImageFormat]::Png);$g.Dispose();$b.Dispose();return [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash($ms.ToArray()))}catch{return 'err'}}
function RectOf($h){$r=New-Object U32+RECT;$null=[U32]::GetWindowRect($h,[ref]$r);return $r}
function Front($h){$null=[U32]::ShowWindow($h,9);$null=[U32]::SetForegroundWindow($h);Start-Sleep 1}
function FindWin($pat){return [U32]::FindByTitle($pat)}
function InvokeInH($h,$name){try{$root=[Windows.Automation.AutomationElement]::FromHandle($h);$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name -and $e.Current.ControlType -eq [Windows.Automation.ControlType]::Button){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();return $true}}catch{}}}catch{};return $false}
function SelectInH($h,$name){try{$root=[Windows.Automation.AutomationElement]::FromHandle($h);$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name -and ($e.Current.ControlType -eq [Windows.Automation.ControlType]::RadioButton -or $e.Current.ControlType -eq [Windows.Automation.ControlType]::CheckBox)){try{$e.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select();return $true}catch{};try{$e.GetCurrentPattern([Windows.Automation.TogglePattern]::Pattern).Toggle();return $true}catch{}}}catch{}}}catch{};return $false}
function WaitBtn($h,$name,$sec){$t=0;while($t -lt $sec){try{$root=[Windows.Automation.AutomationElement]::FromHandle($h);$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){return $true}}catch{}}}catch{};Start-Sleep 3;$t+=3};return $false}
function DumpWins($tag){Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle} | ForEach-Object {Log "$tag win: $($_.ProcessName) :: $($_.MainWindowTitle)"}}
$exe="$PWD\calibre-64bit-9.19.0.msi"
if(!(Test-Path $exe)){
  try{Invoke-WebRequest 'https://download.calibre-ebook.com/9.19.0/calibre-64bit-9.19.0.msi' -OutFile $exe -UseBasicParsing -UserAgent 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36' -MaximumRedirection 5 -TimeoutSec 600;Log 'iwr done'}catch{Log "iwr fail $($_.Exception.Message)"}
}
if(!(Test-Path $exe)){Log 'FATAL no installer';if(Test-Path "$out\log.txt"){Get-Content "$out\log.txt"|ForEach-Object{Write-Output $_}};exit 1}
$sig=Get-AuthenticodeSignature $exe;Log "sig=$($sig.Status) signer=$($sig.SignerCertificate.Subject)"
if($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notlike '*Kovid*'){Log 'FATAL bad signature';if(Test-Path "$out\log.txt"){Get-Content "$out\log.txt"|ForEach-Object{Write-Output $_}};exit 1}
Log "hash=$((Get-FileHash $exe -Algorithm SHA256).Hash.ToLower())"
$sh.MinimizeAll();Start-Sleep 2
$W='calibre.*Setup|Setup.*calibre'
Start-Process $exe
$t=0;$hw=[IntPtr]::Zero;while($t -lt 90){$hw=FindWin $W;if($hw -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
Log "setup handle=$hw t=$t"
if($hw -eq [IntPtr]::Zero){DumpWins 'no-setup'}
$r=RectOf $hw
Mouse;Shot 'p1-license';Log "shot p1 rect=$($r.Left),$($r.Top),$($r.Right),$($r.Bottom)"
$acc=SelectInH $hw '*accept*';Log "accept uia=$acc"
if(!$acc){ClickAt ([int]($r.Left+34)) ([int]($r.Top+277));Log 'accept click +34,+277'}
Start-Sleep 2
$adv=InvokeInH $hw '*Advanced*';Log "advanced uia=$adv"
if(!$adv){ClickAt ([int]($r.Left+375)) ([int]($r.Top+360));Log 'advanced click +375,+360'}
Start-Sleep 4
$hw=FindWin $W
if($hw -ne [IntPtr]::Zero){Front $hw;Mouse;Shot 'p2-options';Log 'shot p2-options'}
$ins=InvokeInH $hw '*Install*';Log "install uia=$ins"
if(!$ins){$r2=RectOf $hw;ClickAt ([int]($r2.Right-100)) ([int]($r2.Bottom-29));Log 'install click right-100,bottom-29'}
Start-Sleep 15
$hw=FindWin $W
if($hw -ne [IntPtr]::Zero){Front $hw;Mouse;Shot 'p3-progress';Log 'shot p3-progress'}
$wf=$false;$t=0
while($t -lt 420){$hw=FindWin $W;if($hw -eq [IntPtr]::Zero){Log "setup gone t=$t";break};if((WaitBtn $hw '*Finish*' 2)){$wf=$true;break};Start-Sleep 5;$t+=5}
Log "finishbtn $wf"
$hw=FindWin $W
if($hw -ne [IntPtr]::Zero){
  Front $hw;Mouse;Shot 'p4-finish';Log 'shot p4-finish'
  $ok=InvokeInH $hw '*Finish*';if(!$ok){$r3=RectOf $hw;ClickAt ([int]($r3.Right-95)) ([int]($r3.Bottom-25))}
  Log "finish clicked ok=$ok";Start-Sleep 20
}
Log "setupGone=$((FindWin $W) -eq [IntPtr]::Zero)"
Get-Process msiexec -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue;Start-Sleep 4
foreach($rmtry in 1..5){Remove-Item $exe -Force -ErrorAction SilentlyContinue;if(!(Test-Path $exe)){break};Start-Sleep 3}
Log "msi gone=$(!(Test-Path $exe))" 

function FindCalMain(){
  $p=Get-Process calibre -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle -and $_.MainWindowTitle -notmatch 'wizard|error|setup'} | Select-Object -First 1
  if($p){return $p.MainWindowHandle}
  return [IntPtr]::Zero
}
$cal=Get-ChildItem "C:\Program Files\Calibre2","C:\Program Files\Calibre" -Filter calibre.exe -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
$cdb=Get-ChildItem "C:\Program Files\Calibre2","C:\Program Files\Calibre" -Filter calibredb.exe -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
Log "cal=$($cal.FullName) cdb=$($cdb.FullName)"
if(!$cal){Log 'FATAL calibre not installed';if(Test-Path "$out\log.txt"){Get-Content "$out\log.txt"|ForEach-Object{Write-Output $_}};exit 1}
$lib="$env:USERPROFILE\Calibre Library"
$book="$PWD\sample-book.txt"
"Sample Book`nby Test Author`n`nChapter 1`nThis is a sample book used only for software tutorial screenshots."|Set-Content $book
Start-Process $cal.FullName
$WZ='wizard'
$t=0;$wz=[IntPtr]::Zero
while($t -lt 120){$wz=FindWin $WZ;if($wz -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
Log "wizard handle=$wz t=$t"
for($i=0;$i -lt 6;$i++){
  $wz=FindWin $WZ
  if($wz -eq [IntPtr]::Zero){Log "wizard gone i=$i";break}
  Front $wz;$r=RectOf $wz
  Mouse;Shot "w$($i+1)-wizard";Log "wizard shot i=$i rect=$($r.Left),$($r.Top),$($r.Right),$($r.Bottom)"
  if((WaitBtn $wz '*Finish*' 2)){$ok=InvokeInH $wz '*Finish*';if(!$ok){ClickAt ([int]($r.Right-90)) ([int]($r.Bottom-20))};Log "wizard finish i=$i ok=$ok";Start-Sleep 25;break}
  $ok=InvokeInH $wz '*Next*';if(!$ok){ClickAt ([int]($r.Right-90)) ([int]($r.Bottom-20))}
  Log "wizard next i=$i ok=$ok";Start-Sleep 6
}
# error dialog from a previous crash, if any: dismiss
$er=FindWin 'ERROR: Contacting calibre';if($er -ne [IntPtr]::Zero){Front $er;[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Log 'calibre error dismissed';Start-Sleep 3}
$t=0;$mh=[IntPtr]::Zero
while($t -lt 150){$mh=FindCalMain;if($mh -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
Log "main handle=$mh t=$t"
Get-Process calibre* -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue;Start-Sleep 5
if($cdb){& $cdb.FullName add --with-library "$lib" "$book" 2>&1 | Out-String | ForEach-Object {Log "cdb: $($_.Trim().Substring(0,[Math]::Min(200,$_.Trim().Length)))"}}
if($cdb){& $cdb.FullName list --with-library "$lib" 2>&1 | Out-String | ForEach-Object {Log "cdblist: $($_.Trim().Substring(0,[Math]::Min(300,$_.Trim().Length)))"}}
Start-Process $cal.FullName
$t=0;$mh=[IntPtr]::Zero;while($t -lt 150){$mh=FindCalMain;if($mh -ne [IntPtr]::Zero){break};$er=FindWin 'ERROR: Contacting calibre';if($er -ne [IntPtr]::Zero){Front $er;[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Log 'error2 dismissed'};Start-Sleep 3;$t+=3}
Log "main2 handle=$mh t=$t"
DumpWins 'after-relaunch'
  if($mh -ne [IntPtr]::Zero){
  Start-Sleep 8;Front $mh
  Keys '{ESC}'
  Mouse;Shot 'a0-library';Log 'a0'
  function OpenWin($key,$pat,$name){
    foreach($try in 1..2){
      Front $mh;Start-Sleep 1
      $r=RectOf $mh
      ClickAt ([int]($r.Left+($r.Right-$r.Left)*0.4)) ([int]($r.Top+($r.Bottom-$r.Top)*0.45));Log "list click try=$try for $name"
      Start-Sleep 1;Keys '^a';Start-Sleep 1;Keys $key
      $t=0;$wh=[IntPtr]::Zero
      while($t -lt 45){$wh=FindWin $pat;if($wh -ne [IntPtr]::Zero -and $wh -ne $mh){break};$wh=[IntPtr]::Zero;Start-Sleep 3;$t+=3}
      if($wh -ne [IntPtr]::Zero){Log "$name handle=$wh try=$try";return $wh}
      Log "$name not found try=$try";DumpWins "miss-$name-$try"
    }
    return [IntPtr]::Zero
  }
  $em=OpenWin 'e' 'metadata' 'editmeta'
  if($em -ne [IntPtr]::Zero){Front $em;Start-Sleep 3;Mouse;Shot 'a1-metadata';Log 'a1'}
  if($em -ne [IntPtr]::Zero){$null=InvokeInH $em 'Cancel';Start-Sleep 2;if((FindWin 'metadata') -ne [IntPtr]::Zero){Front $em;Keys '{ESC}'}};Start-Sleep 3
  $cv=OpenWin 'c' 'convert' 'convert'
  if($cv -ne [IntPtr]::Zero){Front $cv;Start-Sleep 3;Mouse;Shot 'a2-convert';Log 'a2'}
  if($cv -ne [IntPtr]::Zero){Front $cv;Keys '{ESC}';Start-Sleep 2}
}
Remove-Item $book -Force -ErrorAction SilentlyContinue
Log 'finished'
Get-Content "$out\log.txt" | ForEach-Object {Write-Output $_}

