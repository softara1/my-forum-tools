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
$names=@('p1','p2','p3','p4','p5','p6','p7','p8')
$deadline=(Get-Date).AddMinutes(10);$n=0
while((Get-Date) -lt $deadline){
  $hw=FindWin $W
  if($hw -eq [IntPtr]::Zero){Log "setup gone n=$n";break}
  Front $hw
  $r=RectOf $hw
  if($n -lt 8){Mouse;Shot $names[$n];Log "shot $($names[$n]) rect=$($r.Left),$($r.Top),$($r.Right),$($r.Bottom)"}
  $acc=SelectInH $hw '*accept*';if($acc){Log "accept selected n=$n";Start-Sleep 1}
  if((WaitBtn $hw '*Finish*' 2)){
    $ok=InvokeInH $hw '*Finish*';if(!$ok){ClickAt ([int]($r.Right-95)) ([int]($r.Bottom-25))}
    Log "finish clicked n=$n ok=$ok";Start-Sleep 15;break
  }
  $hx=[int]($r.Left+120);$hy=[int]($r.Top+40)
  $h0=HashCrop $hx $hy 400 300
  $adv=$false
  for($k=0;$k -lt 3;$k++){
    $ok=InvokeInH $hw '*Next*';if(!$ok){$ok=InvokeInH $hw '*Install*'}
    if(!$ok){ClickAt ([int]($r.Right-95)) ([int]($r.Bottom-25))}
    Start-Sleep 4
    if((FindWin $W) -eq [IntPtr]::Zero){$adv=$true;break}
    $h1=HashCrop $hx $hy 400 300
    if($h1 -ne $h0){$adv=$true;break}
    Log "click no-effect n=$n k=$k"
    if($k -eq 1){ClickAt ([int]($r.Left+30)) ([int]($r.Top+300));Log 'radio fallback click'}
  }
  if($adv){Log "advanced n=$n";$n++;continue}
  Log "no-advance n=$n waiting-for-finish"
  $wf=WaitBtn $hw '*Finish*' 300;Log "finishbtn $wf"
  Front $hw;Mouse;Shot 'p9-finish'
  $ok=InvokeInH $hw '*Finish*';if(!$ok){$r=RectOf $hw;ClickAt ([int]($r.Right-95)) ([int]($r.Bottom-25))}
  Log 'finish clicked2';Start-Sleep 15;break
}
Log "setupGone=$((FindWin $W) -eq [IntPtr]::Zero)"
$cal=Get-ChildItem "C:\Program Files\Calibre2","C:\Program Files\Calibre" -Filter calibre.exe -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
$cdb=Get-ChildItem "C:\Program Files\Calibre2","C:\Program Files\Calibre" -Filter calibredb.exe -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
Log "cal=$($cal.FullName) cdb=$($cdb.FullName)"
if(!$cal){Log 'FATAL calibre not installed';if(Test-Path "$out\log.txt"){Get-Content "$out\log.txt"|ForEach-Object{Write-Output $_}};exit 1}
$lib="$env:USERPROFILE\Calibre Library"
$book="$PWD\sample-book.txt"
"Sample Book`nby Test Author`n`nChapter 1`nThis is a sample book used only for software tutorial screenshots."|Set-Content $book
Start-Process $cal.FullName
$WZ='welcome wizard'
$t=0;$wz=[IntPtr]::Zero;while($t -lt 150){$wz=FindWin $WZ;if($wz -ne [IntPtr]::Zero){break};$m=FindWin '^calibre';if($m -ne [IntPtr]::Zero -and $t -gt 30){break};Start-Sleep 3;$t+=3}
Log "wizard handle=$wz t=$t"
for($i=0;$i -lt 6;$i++){
  $wz=FindWin $WZ
  if($wz -eq [IntPtr]::Zero){Log "wizard gone i=$i";break}
  Front $wz;$r=RectOf $wz
  Mouse;Shot "w$($i+1)-wizard";Log "wizard shot i=$i rect=$($r.Left),$($r.Top),$($r.Right),$($r.Bottom)"
  if((WaitBtn $wz '*Finish*' 2)){$ok=InvokeInH $wz '*Finish*';if(!$ok){ClickAt ([int]($r.Right-90)) ([int]($r.Bottom-20))};Log "wizard finish i=$i";Start-Sleep 20;break}
  $ok=InvokeInH $wz '*Next*';if(!$ok){ClickAt ([int]($r.Right-90)) ([int]($r.Bottom-20))}
  Log "wizard next i=$i ok=$ok";Start-Sleep 6
}
$t=0;$mh=[IntPtr]::Zero;while($t -lt 150){$m=FindWin '^calibre';if($m -ne [IntPtr]::Zero){$mh=$m;break};Start-Sleep 3;$t+=3}
Log "main handle=$mh t=$t"
Get-Process calibre* -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue;Start-Sleep 5
if($cdb){& $cdb.FullName add --with-library "$lib" "$book" 2>&1 | Out-String | ForEach-Object {Log "cdb: $($_.Trim().Substring(0,[Math]::Min(200,$_.Trim().Length)))"}}
Start-Process $cal.FullName
$t=0;$mh=[IntPtr]::Zero;while($t -lt 150){$m=FindWin '^calibre';if($m -ne [IntPtr]::Zero){$mh=$m;break};Start-Sleep 3;$t+=3}
Log "main2 handle=$mh t=$t"
DumpWins 'after-relaunch'
if($mh -ne [IntPtr]::Zero){
  Start-Sleep 8;Front $mh
  Keys '{ESC}'
  Mouse;Shot 'a0-library';Log 'a0'
  $r=RectOf $mh
  ClickAt ([int]($r.Left+($r.Right-$r.Left)*0.5)) ([int]($r.Top+($r.Bottom-$r.Top)*0.45));Log 'book row click'
  Start-Sleep 2;Keys 'e'
  $t=0;$em=[IntPtr]::Zero;while($t -lt 60){$em=FindWin 'edit metadata';if($em -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3};Log "editmeta handle=$em"
  if($em -ne [IntPtr]::Zero){Front $em;Start-Sleep 3;Mouse;Shot 'a1-metadata';Log 'a1'}
  if($em -ne [IntPtr]::Zero){$null=InvokeInH $em 'Cancel'};Start-Sleep 3
  Front $mh;Keys '{ESC}';Start-Sleep 2
  $r=RectOf $mh
  ClickAt ([int]($r.Left+($r.Right-$r.Left)*0.5)) ([int]($r.Top+($r.Bottom-$r.Top)*0.45))
  Start-Sleep 2;Keys 'c'
  $t=0;$cv=[IntPtr]::Zero;while($t -lt 60){$cv=FindWin 'convert';if($cv -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3};Log "convert handle=$cv"
  if($cv -ne [IntPtr]::Zero){Front $cv;Start-Sleep 3;Mouse;Shot 'a2-convert';Log 'a2'}
}
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
Get-Content "$out\log.txt" | ForEach-Object {Write-Output $_}
