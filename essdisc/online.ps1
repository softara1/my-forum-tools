param([string]$Url,[string]$LocalFile,[string]$Name,[string]$Kind,[string]$ArgB64,[string]$Kill,[string]$Done)
$ErrorActionPreference="Stop"; $File=$LocalFile
$env:PSModulePath=[Environment]::GetEnvironmentVariable('PSModulePath','Machine')
$al=''
if($ArgB64){ $al=[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($ArgB64)) }
function Link($target,$name){
  try{ $w=New-Object -ComObject WScript.Shell
    foreach($d in @([Environment]::GetFolderPath('CommonPrograms'),[Environment]::GetFolderPath('CommonDesktopDirectory'))){
      $l=$w.CreateShortcut((Join-Path $d ($name+'.lnk'))); $l.TargetPath=$target; $l.WorkingDirectory=(Split-Path $target); $l.Save() } }catch{}
}
try{
  if($Url){
    [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12 -bor 12288
    $dir=Join-Path $env:TEMP 'softara_dl'; New-Item -ItemType Directory -Force -Path $dir | Out-Null
    $ext=$Kind; if($Kind -eq 'portable'){$ext='exe'}
    $File=Join-Path $dir ($Name+'.'+$ext)
    if(Test-Path $File){Remove-Item $File -Force}
    $wc=New-Object Net.WebClient; $wc.Headers['User-Agent']='Mozilla/5.0'
    $wc.DownloadFile($Url,$File)
    if((Get-Item $File).Length -lt 100KB){ throw 'small' }
    if($Kind -ne 'zip'){ $sig=Get-AuthenticodeSignature $File; if($sig.Status -ne 'Valid'){ throw ('sig '+$sig.Status) } }
  }
  switch($Kind){
    'exe'  { $p=Start-Process -FilePath $File -ArgumentList $al -PassThru; $w=0; while(-not $p.HasExited -and $w -lt 900){ if($Kill){ Get-Process $Kill -ErrorAction SilentlyContinue | Stop-Process -Force }; Start-Sleep 2; $w+=2 }; if(-not $p.HasExited){ throw 'timeout' }; if(@(0,3010,1641,1638) -notcontains $p.ExitCode){ throw ('exit '+$p.ExitCode) } }
    'msi'  { $p=Start-Process msiexec.exe -ArgumentList ('/i "'+$File+'" '+$al) -Wait -PassThru; if(@(0,3010,1641,1638) -notcontains $p.ExitCode){ throw ('exit '+$p.ExitCode) } }
    'msix' { Add-AppxPackage -Path $File }
    'zip'  { $t=Join-Path $env:ProgramFiles $Name; Add-Type -AssemblyName System.IO.Compression.FileSystem; if(Test-Path $t){Remove-Item $t -Recurse -Force}; [IO.Compression.ZipFile]::ExtractToDirectory($File,$t)
             $e=Get-ChildItem $t -Filter *.exe -Recurse | Select-Object -First 1; if($e){ Link $e.FullName $Name } }
    'portable' { $t=Join-Path $env:ProgramFiles $Name; New-Item -ItemType Directory -Force -Path $t | Out-Null
             Copy-Item $File $t -Force; $e=Get-ChildItem $t -Filter *.exe | Select-Object -First 1; Link $e.FullName $Name }
  }
  'ok' | Out-File -Encoding ascii $Done
}catch{
  ('fail '+$_.Exception.Message) | Out-File -Encoding ascii $Done
}
