$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class U32{
 [DllImport("user32.dll")]public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")]public static extern void mouse_event(int f,int x,int y,int d,int e);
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
$out="$PWD\calibre-shots";New-Item -ItemType Directory -Force $out|Out-Null
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log-adv.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function ClickAt($x,$y){[U32]::SetCursorPos([int]$x,[int]$y);Start-Sleep -Milliseconds 400;[U32]::mouse_event(2,0,0,0,0);Start-Sleep -Milliseconds 150;[U32]::mouse_event(4,0,0,0,0);Start-Sleep 2}
function RectOf($h){$r=New-Object U32+RECT;$null=[U32]::GetWindowRect($h,[ref]$r);return $r}
function FindWin($pat){return [U32]::FindByTitle($pat)}
function Front($h){$null=[U32]::ShowWindow($h,9);$null=[U32]::SetForegroundWindow($h);Start-Sleep 1}
$exe="$PWD\calibre-64bit-9.19.0.msi"
if(!(Test-Path $exe)){try{Invoke-WebRequest 'https://download.calibre-ebook.com/9.19.0/calibre-64bit-9.19.0.msi' -OutFile $exe -UseBasicParsing -UserAgent 'Mozilla/5.0' -MaximumRedirection 5 -TimeoutSec 600;Log 'iwr done'}catch{Log "iwr fail $($_.Exception.Message)";exit 1}}
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll();Start-Sleep 2
$W='calibre.*Setup|Setup.*calibre'
Start-Process $exe
$t=0;$hw=[IntPtr]::Zero;while($t -lt 90){$hw=FindWin $W;if($hw -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
Log "setup handle=$hw t=$t"
if($hw -eq [IntPtr]::Zero){Log 'FATAL no setup';exit 1}
$r=RectOf $hw
Mouse;Shot 'adv-p1-license';Log "shot p1 rect=$($r.Left),$($r.Top),$($r.Right),$($r.Bottom)"
ClickAt ([int]($r.Left+34)) ([int]($r.Top+277));Log 'accept click'
Start-Sleep 2
ClickAt ([int]($r.Left+248)) ([int]($r.Top+360));Log 'ADVANCED click +248,+360'
Start-Sleep 5
$hw=FindWin $W
if($hw -ne [IntPtr]::Zero){Front $hw;Mouse;Shot 'p2-advanced';Log 'shot p2-advanced'}
# back out: Cancel on advanced page returns or exits; then Cancel on main page exits
$hw=FindWin $W
if($hw -ne [IntPtr]::Zero){$r=RectOf $hw;ClickAt ([int]($r.Left+444)) ([int]($r.Top+360));Log 'cancel1 click';Start-Sleep 4}
$hw=FindWin $W
if($hw -ne [IntPtr]::Zero){$r=RectOf $hw;ClickAt ([int]($r.Left+444)) ([int]($r.Top+360));Log 'cancel2 click';Start-Sleep 4}
Get-Process msiexec -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep 3
foreach($i in 1..5){Remove-Item $exe -Force -ErrorAction SilentlyContinue;if(!(Test-Path $exe)){break};Start-Sleep 3}
Log "msi gone=$(!(Test-Path $exe))"
Log 'finished'
Get-Content "$out\log-adv.txt" | ForEach-Object {Write-Output $_}
