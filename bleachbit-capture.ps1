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
function ClickAt($x,$y){[U32]::SetCursorPos([int]$x,[int]$y);Start-Sleep -Milliseconds 400;[U32]::mouse_event(2,0,0,0,0);Start-Sleep -Milliseconds 150;[U32]::mouse_event(4,0,0,0,0);Start-Sleep 2}
function HashCrop($x,$y,$w,$h){try{$b=New-Object Drawing.Bitmap $w,$h;$g=[Drawing.Graphics]::FromImage($b);$g.CopyFromScreen($x,$y,0,0,(New-Object Drawing.Size($w,$h)));$ms=New-Object IO.MemoryStream;$b.Save($ms,[Drawing.Imaging.ImageFormat]::Png);$g.Dispose();$b.Dispose();return [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash($ms.ToArray()))}catch{return 'err'}}
function PixelAt($x,$y){try{$b=New-Object Drawing.Bitmap 1,1;$g=[Drawing.Graphics]::FromImage($b);$g.CopyFromScreen([int]$x,[int]$y,0,0,(New-Object Drawing.Size(1,1)));$c=$b.GetPixel(0,0);$g.Dispose();$b.Dispose();return "$($c.R),$($c.G),$($c.B)"}catch{return 'err'}}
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
    Log "main rect=$($r.Left),$($r.Top),$($r.Right),$($r.Bottom)"
    # Temporary files row calibration from v9 shot: checkbox at rel (230,220), row label rel x 90, selected-row blue = 21,83,158
    $h0=HashCrop ([int]($r.Left+222)) ([int]($r.Top+212)) 24 24
    Log "cb region hash0=$h0"
    $tgl=$false
    try{$root=[Windows.Automation.AutomationElement]::FromHandle($bh2);$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){if($e.Current.ControlType -eq [Windows.Automation.ControlType]::CheckBox -and $e.Current.Name -like 'Temporary*'){$e.GetCurrentPattern([Windows.Automation.TogglePattern]::Pattern).Toggle();$tgl=$true;break}}}catch{Log "tgl uia err"}
    Log "toggle temp uia=$tgl"
    if(!$tgl){
      $errVM=-1
      foreach($corr in @(25,0,50,75)){
        Front $bh2
        ClickAt ([int]($r.Left+90)) ([int]($r.Top+220+$corr))
        Start-Sleep 1
        # find which row got selected: scan rel y 174..266 step 23 for the blue highlight
        $selRel=-1
        foreach($ry in @(68,91,114,137,160,183,206,229,252)){
          $px=PixelAt ([int]($r.Left+150)) ([int]($r.Top+$ry))
          $parts=$px -split ','
          if($parts.Count -eq 3 -and [int]$parts[2] -gt 110 -and [int]$parts[0] -lt 90){$selRel=$ry;Log "selected row at rel y=$ry px=$px corr=$corr";break}
        }
        if($selRel -eq 220){
          $errVM=$corr;Log "calibrated errVM=$errVM"
          ClickAt ([int]($r.Left+230)) ([int]($r.Top+220+$errVM));Log "checkbox click +230,+(220+$errVM)"
          Start-Sleep 1
          $h1=HashCrop ([int]($r.Left+222)) ([int]($r.Top+212)) 24 24
          Log "cb hash1=$h1"
          if($h1 -ne $h0){$tgl=$true;Log 'CHECKBOX TOGGLED via click';break}
          # fallback: row selected, use SPACE
          [System.Windows.Forms.SendKeys]::SendWait(' ');Start-Sleep 1
          $h2=HashCrop ([int]($r.Left+222)) ([int]($r.Top+212)) 24 24
          Log "cb hash2=$h2"
          if($h2 -ne $h0){$tgl=$true;Log 'CHECKBOX TOGGLED via SPACE';break}
        } elseif($selRel -ge 0) {
          $errVM=$corr-($selRel-220);Log "derived errVM=$errVM from selRel=$selRel corr=$corr"
          ClickAt ([int]($r.Left+230)) ([int]($r.Top+220+$errVM));Log "checkbox click +230,+(220+$errVM)"
          Start-Sleep 1
          $h1=HashCrop ([int]($r.Left+222)) ([int]($r.Top+212)) 24 24
          Log "cb hash1=$h1"
          if($h1 -ne $h0){$tgl=$true;Log 'CHECKBOX TOGGLED via derived click';break}
          # re-select target row then SPACE
          ClickAt ([int]($r.Left+90)) ([int]($r.Top+220+$errVM));Start-Sleep 1
          [System.Windows.Forms.SendKeys]::SendWait(' ');Start-Sleep 1
          $h2=HashCrop ([int]($r.Left+222)) ([int]($r.Top+212)) 24 24
          if($h2 -ne $h0){$tgl=$true;Log 'CHECKBOX TOGGLED via derived+SPACE';break}
        } else {Log "no selected row detected corr=$corr"}
      }
      if(-not $tgl){Log 'FAIL checkbox not toggled';Mouse;Shot 'a2-fail'}
    }
    Start-Sleep 2;Mouse;Shot 'a2-checked';Log "a2-checked tgl=$tgl"
    if($tgl){
      if($errVM -lt 0){$errVM=25}
      $cl=$false
      try{$root=[Windows.Automation.AutomationElement]::FromHandle($bh2);$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){if($e.Current.ControlType -eq [Windows.Automation.ControlType]::Button -and $e.Current.Name -eq 'Clean'){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();$cl=$true;break}}}catch{Log "clean uia err"}
      Log "clean btn uia=$cl"
      # Clean toolbar button at rel (126,23); clicks need +errVM
      $cd=[IntPtr]::Zero
      foreach($cyCorr in @($errVM,($errVM+25),($errVM-25))){
        Front $bh2
        ClickAt ([int]($r.Left+126)) ([int]($r.Top+23+$cyCorr));Log "clean click +126,+(23+$cyCorr)"
        $t=0
        while($t -lt 10){foreach($pat in @('onfirm','elete','sure')){$cd=FindWin $pat;if($cd -ne [IntPtr]::Zero -and $cd -ne $bh2){break};$cd=[IntPtr]::Zero};if($cd -ne [IntPtr]::Zero){break};Start-Sleep 2;$t+=2}
        if($cd -ne [IntPtr]::Zero){Log "confirm dialog found t=$t";break}
        # also try Alt+C mnemonic
        Front $bh2;[System.Windows.Forms.SendKeys]::SendWait('%c');Log 'alt+c sent'
        $t=0
        while($t -lt 8){foreach($pat in @('onfirm','elete','sure')){$cd=FindWin $pat;if($cd -ne [IntPtr]::Zero -and $cd -ne $bh2){break};$cd=[IntPtr]::Zero};if($cd -ne [IntPtr]::Zero){break};Start-Sleep 2;$t+=2}
        if($cd -ne [IntPtr]::Zero){Log "confirm dialog found after alt+c";break}
      }
      Log "confirm handle=$cd"
      Start-Sleep 2;Mouse;Shot 'a3-confirm';Log 'a3-confirm'
      if($cd -eq [IntPtr]::Zero){Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle} | ForEach-Object {Log "winC: $($_.ProcessName) :: $($_.MainWindowTitle)"}}
      if($cd -ne [IntPtr]::Zero){
        $del=$false
        try{$root=[Windows.Automation.AutomationElement]::FromHandle($cd);$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){if($e.Current.ControlType -eq [Windows.Automation.ControlType]::Button -and $e.Current.Name -like '*elete*'){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();$del=$true;break}}}catch{Log "del uia err"}
        Log "delete btn uia=$del"
        if(!$del){
          $rd=RectOf $cd
          foreach($dy in @($errVM,($errVM+25),0)){
            ClickAt ([int]($rd.Right-70)) ([int]($rd.Bottom-35+$dy));Log "delete click right-70,bottom-(35-$dy) dy=$dy"
            Start-Sleep 5
            if((FindWin 'onfirm') -eq [IntPtr]::Zero -and (FindWin 'elete') -eq [IntPtr]::Zero){$del=$true;Log 'dialog gone after click';break}
          }
        }
        if(!$del){$cdStill=FindWin 'onfirm';if($cdStill -ne [IntPtr]::Zero){Front $cdStill;[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Log 'delete ENTER fallback';Start-Sleep 3}}
        Start-Sleep 25
      }
      Mouse;Shot 'a4-done';Log 'a4-done'
    } else {
      Log 'SKIP clean: nothing checked'
    }
  }
}
Remove-Item $exe -Force -ErrorAction SilentlyContinue
Log 'finished'
