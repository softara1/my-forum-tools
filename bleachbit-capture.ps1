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
    # v11: clicks are EXACT; GetWindowRect.Top sits ~22-26px ABOVE the visible window.
    # Temporary files row: visual y = rect.Top+242, checkbox visual x = rect.Left+256 (from v9/v10 shots).
    $cbx=[int]($r.Left+246);$cby=[int]($r.Top+232)
    $tgl=$false
    try{$root=[Windows.Automation.AutomationElement]::FromHandle($bh2);$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){if($e.Current.ControlType -eq [Windows.Automation.ControlType]::CheckBox -and $e.Current.Name -like 'Temporary*'){$e.GetCurrentPattern([Windows.Automation.TogglePattern]::Pattern).Toggle();$tgl=$true;break}}}catch{Log "tgl uia err"}
    Log "toggle temp uia=$tgl"
    if(!$tgl){
      # focus the tree with one forgiving click in its middle
      ClickAt ([int]($r.Left+200)) ([int]($r.Top+300));Log 'tree focus click'
      [System.Windows.Forms.SendKeys]::SendWait('{HOME}');Start-Sleep 1
      # adaptive DOWN navigation: stop when the blue selected band reaches the Temporary files row
      $targetY=[int]($r.Top+242);$onRow=$false
      for($i=0;$i -lt 14;$i++){
        $px=PixelAt ([int]($r.Left+150)) $targetY
        $parts=$px -split ','
        if($parts.Count -eq 3 -and [int]$parts[2] -gt 110 -and [int]$parts[0] -lt 90){$onRow=$true;Log "on Temporary files row after $i downs px=$px";break}
        [System.Windows.Forms.SendKeys]::SendWait('{DOWN}');Start-Sleep -Milliseconds 600
      }
      Log "onRow=$onRow"
      $h0=HashCrop $cbx $cby 20 20;Log "cb hash0=$h0"
      [System.Windows.Forms.SendKeys]::SendWait(' ');Start-Sleep 2
      $h1=HashCrop $cbx $cby 20 20;Log "cb hash1=$h1"
      if($h1 -ne $h0){$tgl=$true;Log 'CHECKBOX TOGGLED via kb'}
      if(!$tgl){
        # exact click on the checkbox square
        ClickAt ([int]($r.Left+256)) ([int]($r.Top+242));Log 'checkbox exact click'
        Start-Sleep 1
        $h2=HashCrop $cbx $cby 20 20;Log "cb hash2=$h2"
        if($h2 -ne $h0){$tgl=$true;Log 'CHECKBOX TOGGLED via exact click'}
      }
      if(!$tgl){Log 'FAIL checkbox not toggled';Mouse;Shot 'a2-fail'}
    }
    Start-Sleep 2;Mouse;Shot 'a2-checked';Log "a2-checked tgl=$tgl"
    if($tgl){
      $cd=[IntPtr]::Zero
      # Clean toolbar button: visual rel (150,45); clicks exact
      ClickAt ([int]($r.Left+150)) ([int]($r.Top+45));Log 'clean click rel 150,45'
      $t=0
      while($t -lt 12){$cd=FindWin 'onfirm';if($cd -ne [IntPtr]::Zero -and $cd -ne $bh2){break};$cd=[IntPtr]::Zero;Start-Sleep 2;$t+=2}
      if($cd -eq [IntPtr]::Zero){Front $bh2;[System.Windows.Forms.SendKeys]::SendWait('%c');Log 'alt+c sent';$t=0;while($t -lt 8){$cd=FindWin 'onfirm';if($cd -ne [IntPtr]::Zero -and $cd -ne $bh2){break};$cd=[IntPtr]::Zero;Start-Sleep 2;$t+=2}}
      Log "confirm handle=$cd"
      Start-Sleep 2;Mouse;Shot 'a3-confirm';Log 'a3-confirm'
      if($cd -ne [IntPtr]::Zero){
        # Delete is the LEFT button: center rel to dialog ~(173, bottom-22); Alt+D mnemonic first
        Front $cd;[System.Windows.Forms.SendKeys]::SendWait('%d');Log 'alt+d sent'
        Start-Sleep 6
        if((FindWin 'onfirm') -ne [IntPtr]::Zero){
          $rd=RectOf $cd
          ClickAt ([int]($rd.Left+173)) ([int]($rd.Bottom-22));Log 'delete exact click'
          Start-Sleep 6
        }
        if((FindWin 'onfirm') -ne [IntPtr]::Zero){Front $cd;[System.Windows.Forms.SendKeys]::SendWait('{TAB}');Start-Sleep 1;[System.Windows.Forms.SendKeys]::SendWait(' ');Log 'tab+space fallback';Start-Sleep 5}
        Log "dialog gone=$((FindWin 'onfirm') -eq [IntPtr]::Zero)"
        Start-Sleep 25
      } else {Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle} | ForEach-Object {Log "winC: $($_.ProcessName) :: $($_.MainWindowTitle)"}}
      Mouse;Shot 'a4-done';Log 'a4-done'
    } else {
      Log 'SKIP clean: nothing checked'
    }
  }
}
Remove-Item $exe -Force -ErrorAction SilentlyContinue
Log 'finished'
