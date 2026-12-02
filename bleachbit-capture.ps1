$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class U32{
 [DllImport("user32.dll")]public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")]public static extern void mouse_event(int f,int x,int y,int d,int e);
 [DllImport("user32.dll")]public static extern System.IntPtr GetForegroundWindow();
 [DllImport("user32.dll")]public static extern bool GetWindowRect(System.IntPtr h, out RECT r);
 [DllImport("user32.dll")]public static extern bool SetForegroundWindow(System.IntPtr h);
 [DllImport("user32.dll")]public static extern bool ShowWindow(System.IntPtr h, int c);
 [DllImport("user32.dll")]public static extern bool EnumWindows(EnumProc cb, System.IntPtr l);
 [DllImport("user32.dll")]public static extern int GetWindowText(System.IntPtr h, System.Text.StringBuilder s, int n);
 [DllImport("user32.dll")]public static extern bool IsWindowVisible(System.IntPtr h);
 public delegate bool EnumProc(System.IntPtr h, System.IntPtr l);
 public struct RECT{public int Left;public int Top;public int Right;public int Bottom;}
 public static System.IntPtr FindByTitle(string pat){
   System.IntPtr found=System.IntPtr.Zero;
   EnumWindows((h,l)=>{ if(!IsWindowVisible(h))return true; var sb=new System.Text.StringBuilder(512); GetWindowText(h,sb,512); var t=sb.ToString(); if(t.Length>0 && System.Text.RegularExpressions.Regex.IsMatch(t,pat,System.Text.RegularExpressions.RegexOptions.IgnoreCase)){found=h;return false;} return true;},System.IntPtr.Zero);
   return found;
 }
}
"@
$out="$PWD\bleachbit-shots";New-Item -ItemType Directory -Force $out|Out-Null;Remove-Item "$out\*" -Force -ErrorAction SilentlyContinue
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function ClickAt($x,$y){[U32]::SetCursorPos($x,$y);Start-Sleep -Milliseconds 400;[U32]::mouse_event(2,0,0,0,0);Start-Sleep -Milliseconds 150;[U32]::mouse_event(4,0,0,0,0);Start-Sleep 2}
function HashCrop($x,$y,$w,$h){try{$b=New-Object Drawing.Bitmap $w,$h;$g=[Drawing.Graphics]::FromImage($b);$g.CopyFromScreen($x,$y,0,0,(New-Object Drawing.Size($w,$h)));$ms=New-Object IO.MemoryStream;$b.Save($ms,[Drawing.Imaging.ImageFormat]::Png);$g.Dispose();$b.Dispose();return [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash($ms.ToArray()))}catch{return 'err'}}
function ProcWin($titlePat){$p=Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle -like $titlePat} | Select-Object -First 1;if($p){return $p.MainWindowHandle};return [IntPtr]::Zero}
function RectOf($h){$r=New-Object U32+RECT;$null=[U32]::GetWindowRect($h,[ref]$r);return $r}
function FindWin($pat){return [U32]::FindByTitle($pat)}
function Front($h){$null=[U32]::ShowWindow($h,9);$null=[U32]::SetForegroundWindow($h);Start-Sleep 1}
$exe="$PWD\BleachBit-6.0.6-setup.exe"
$expect='a8d27535cdc53e89c21090eabca6026d32c4d385863f8dfc6fc8814bda7881c4'
if(!(Test-Path $exe)){try{Invoke-WebRequest 'https://download.bleachbit.org/BleachBit-6.0.6-setup.exe' -OutFile $exe -UseBasicParsing -UserAgent 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36' -MaximumRedirection 5 -TimeoutSec 300;Log 'iwr done'}catch{Log "iwr fail $($_.Exception.Message)"}}
if(!(Test-Path $exe)){Log 'FATAL no installer';exit 1}
$h=(Get-FileHash $exe -Algorithm SHA256).Hash.ToLower();Log "sha256=$h"
if($h -ne $expect){Log 'FATAL sha256 MISMATCH';exit 1}
$sh.MinimizeAll();Start-Sleep 2
$Wt='*BleachBit*Setup*'
Start-Process $exe
$t=0;while($t -lt 60){if((ProcWin 'Installer Language') -ne [IntPtr]::Zero -or (ProcWin $Wt) -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
Start-Sleep 4
Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle} | ForEach-Object {Log "win: $($_.ProcessName) :: $($_.MainWindowTitle)"}
$lh=ProcWin 'Installer Language'
if($lh -ne [IntPtr]::Zero){
  Front $lh;Mouse;Shot 'p0-language'
  $okI=$false
  try{$kids=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Children,[Windows.Automation.Condition]::TrueCondition);foreach($e in $kids){if($e.Current.Name -eq 'Installer Language'){$all=$e.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($b in $all){if($b.Current.Name -eq 'OK' -and $b.Current.ControlType -eq [Windows.Automation.ControlType]::Button){$b.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();$okI=$true;break}};break}}}catch{Log "lang uia err"}
  Log "lang uia ok=$okI"
  if(!$okI){Front $lh;[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Log 'lang enter sent'}
  Start-Sleep 3
}
$t=0;while($t -lt 300){if((ProcWin $Wt) -ne [IntPtr]::Zero){break};if(($t % 30) -eq 0){Log "waiting setup t=$t"};Start-Sleep 3;$t+=3}
$h0w=ProcWin $Wt;Log "setup handle=$h0w t=$t"
if($h0w -eq [IntPtr]::Zero){Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle} | ForEach-Object {Log "win2: $($_.ProcessName) :: $($_.MainWindowTitle)"}}
$bbinst="${env:ProgramFiles(x86)}\BleachBit\bleachbit.exe"
$names=@('p1','p2','p3','p4','p5','p6','p7','p8')
$deadline=(Get-Date).AddMinutes(12);$n=0
while((Get-Date) -lt $deadline){
  $hw=ProcWin $Wt
  if($hw -eq [IntPtr]::Zero){Log "setup gone n=$n";break}
  Front $hw
  $r=RectOf $hw
  if($n -lt 8){Mouse;Shot $names[$n];Log "shot $($names[$n]) rect=$($r.Left),$($r.Top),$($r.Right),$($r.Bottom)"}
  $cx=[int]($r.Right-141);$cy=[int]($r.Bottom-23)
  if(Test-Path $bbinst){
    Log "installed file present n=$n - finish clicking"
    for($k=0;$k -lt 10;$k++){ClickAt $cx $cy;Start-Sleep 8;if((ProcWin $Wt) -eq [IntPtr]::Zero){Log "finish closed k=$k";break};Log "finish wait k=$k"}
    break
  }
  $hx=[int]($r.Left+155);$hy=[int]($r.Top+40)
  $c0=HashCrop $hx $hy 300 200
  $adv=$false
  for($k=0;$k -lt 5;$k++){
    ClickAt $cx $cy;Start-Sleep 4
    if((ProcWin $Wt) -eq [IntPtr]::Zero){$adv=$true;break}
    $c1=HashCrop $hx $hy 300 200
    if($c1 -ne $c0){$adv=$true;break}
    Log "click no-effect n=$n k=$k"
    if($k -eq 1){
      Front $hw
      ClickAt ([int]($r.Left+29)) ([int]($r.Top+300));Log 'license radio click at +29,+300'
      Start-Sleep 2
    }
    if($k -eq 3){
      Front $hw
      [System.Windows.Forms.SendKeys]::SendWait('%a');Log 'alt+a accept sent'
      Start-Sleep 2
    }
  }
  if($adv){Log "advanced n=$n"}else{Log "stuck n=$n sleeping";Start-Sleep 30}
  $n++
}
Log "pages=$n setupGone=$((ProcWin $Wt) -eq [IntPtr]::Zero)"
$A=$false;$bh=[IntPtr]::Zero;$t=0
while($t -lt 120){$p=Get-Process bleachbit -ErrorAction SilentlyContinue | Select-Object -First 1;if($p -and $p.MainWindowHandle -ne [IntPtr]::Zero){$bh=$p.MainWindowHandle;$A=$true;break};Start-Sleep 3;$t+=3}
Log "bbwin $A t=$t"
if(!$A){
  if(Test-Path $bbinst){Log "launch $bbinst";Start-Process $bbinst;$t=0;while($t -lt 120){$p=Get-Process bleachbit -ErrorAction SilentlyContinue | Select-Object -First 1;if($p -and $p.MainWindowHandle -ne [IntPtr]::Zero){$bh=$p.MainWindowHandle;$A=$true;break};Start-Sleep 3;$t+=3};Log "bbwin2 $A"}
}
Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle} | ForEach-Object {Log "win3: $($_.ProcessName) :: $($_.MainWindowTitle)"}
if($A){
  $fc=[IntPtr]::Zero;$t=0
  while($t -lt 45){$fc=FindWin 'Font check';if($fc -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
  Log "fontcheck handle=$fc t=$t"
  if($fc -ne [IntPtr]::Zero){
    Front $fc;Mouse;Shot 'a0-fontcheck';Log 'a0-fontcheck'
    $rf=RectOf $fc
    $okf=$false
    try{$root=[Windows.Automation.AutomationElement]::FromHandle($fc);$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){if($e.Current.ControlType -eq [Windows.Automation.ControlType]::Button -and $e.Current.Name -like '*okay*'){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();$okf=$true;break}}}catch{Log "fc uia err"}
    Log "fc uia ok=$okf"
    if(!$okf){ClickAt ([int]($rf.Left+122)) ([int]($rf.Top+120));Log 'fc fallback click'}
    Start-Sleep 3
    if((FindWin 'Font check') -ne [IntPtr]::Zero){Front $fc;[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 3;Log 'fc enter fallback'}
    Log "fc gone=$((FindWin 'Font check') -eq [IntPtr]::Zero)"
  }
  $bh2=[IntPtr]::Zero;$p=Get-Process bleachbit -ErrorAction SilentlyContinue | Select-Object -First 1
  if($p){$bh2=$p.MainWindowHandle}
  if($bh2 -ne [IntPtr]::Zero){
    Front $bh2;Start-Sleep 2
    Mouse;Shot 'a1-main';Log 'a1-main'
    $r=RectOf $bh2
    $tgl=$false
    try{$root=[Windows.Automation.AutomationElement]::FromHandle($bh2);$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){if($e.Current.ControlType -eq [Windows.Automation.ControlType]::CheckBox -and $e.Current.Name -like 'Temporary*'){$e.GetCurrentPattern([Windows.Automation.TogglePattern]::Pattern).Toggle();$tgl=$true;break}}}catch{Log "tgl uia err"}
    Log "toggle temp $tgl"
    if(!$tgl){
      Front $bh2
      ClickAt ([int]($r.Left+90)) ([int]($r.Top+85));Log 'row click +90,+85 (first row label)'
      Start-Sleep 1
      for($i=0;$i -lt 6;$i++){[System.Windows.Forms.SendKeys]::SendWait('{DOWN}');Start-Sleep -Milliseconds 500}
      [System.Windows.Forms.SendKeys]::SendWait(' ');Log 'keyboard: 6xDOWN + SPACE'
      Start-Sleep 1
    }
    Start-Sleep 2;Mouse;Shot 'a2-checked';Log 'a2-checked'
    $cl=$false
    try{$root=[Windows.Automation.AutomationElement]::FromHandle($bh2);$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){if($e.Current.ControlType -eq [Windows.Automation.ControlType]::Button -and $e.Current.Name -eq 'Clean'){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();$cl=$true;break}}}catch{Log "clean uia err"}
    Log "clean btn $cl"
    if(!$cl){ClickAt ([int]($r.Left+108)) ([int]($r.Top+27));Log 'clean fallback click +108,+27'}
    Start-Sleep 8;Mouse;Shot 'a3-confirm';Log 'a3-confirm'
    $cd=[IntPtr]::Zero;$t=0
    while($t -lt 30){foreach($pat in @('onfirm','elete','sure','BleachBit')){$cd=FindWin $pat;if($cd -ne [IntPtr]::Zero -and $cd -ne $bh2){break};$cd=[IntPtr]::Zero};if($cd -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
    Log "confirm handle=$cd t=$t"
    if($cd -eq [IntPtr]::Zero){Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle} | ForEach-Object {Log "winC: $($_.ProcessName) :: $($_.MainWindowTitle)"}}
    if($cd -ne [IntPtr]::Zero){
      $del=$false
      try{$root=[Windows.Automation.AutomationElement]::FromHandle($cd);$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){if($e.Current.ControlType -eq [Windows.Automation.ControlType]::Button -and $e.Current.Name -like '*elete*'){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();$del=$true;break}}}catch{Log "del uia err"}
      Log "delete btn $del"
      if(!$del){$rd=RectOf $cd;ClickAt ([int]($rd.Right-70)) ([int]($rd.Bottom-35));Log 'delete fallback click right-70,bottom-35'}
      Start-Sleep 4
      $cdStill=FindWin 'onfirm';if($cdStill -ne [IntPtr]::Zero){Front $cdStill;[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Log 'delete ENTER fallback';Start-Sleep 3}
      Start-Sleep 25
    }
    Mouse;Shot 'a4-done';Log 'a4-done'
  }
}
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
