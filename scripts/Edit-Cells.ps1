param(
 [Parameter(Mandatory)][string]$Source,
 [Parameter(Mandatory)][string]$Destination,
 [Parameter(Mandatory)][string]$Changes,
 [string]$Python='python'
)
$ErrorActionPreference='Stop'
$src=(Get-Item -LiteralPath $Source).FullName
$dst=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
$spec=(Get-Item -LiteralPath $Changes).FullName
if($src -notmatch '\.hwpx?$' -or $dst -notmatch '\.hwpx?$'){throw 'Expected HWP or HWPX'}
$fmt=[IO.Path]::GetExtension($dst).TrimStart('.').ToUpperInvariant()
$pdf=[IO.Path]::ChangeExtension($dst,'pdf')
foreach($path in $dst,$pdf){if(Test-Path -LiteralPath $path){throw 'Output exists'}}
$hash=(Get-FileHash -LiteralPath $src).Hash
$tmp=New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString()))
$h=$null
function Save-Copy($file,$format){
 if(!$h.SaveAs($file,$format,'')){throw "Save failed for $format"}
 $null=$h.Clear(1)
}
function Open-Copy($file){
 if(!$h.Open($file,'','')){throw "Open failed ($([IO.Path]::GetExtension($file)))"}
}
try{
 $h=New-Object -ComObject HWPFrame.HwpObject
 $h.XHwpWindows.Item(0).Visible=$true
 Open-Copy $src
 $pages=$h.PageCount
 $base=Join-Path $tmp.FullName 'base.hwpx'
 $edited=Join-Path $tmp.FullName 'edited.hwpx'
 $before=Join-Path $tmp.FullName 'before.pdf'
 if(!$h.SaveAs($before,'PDF','')){throw 'Baseline PDF failed'}
 Save-Copy $base 'HWPX'
 & $Python "$PSScriptRoot\cells.py" $base $edited $spec
 if($LASTEXITCODE -ne 0){throw 'Cell edit rejected'}
 Open-Copy $edited
 $text=$h.GetTextFile('TEXT','')
 $out=Join-Path $tmp.FullName "result.$fmt"
 Save-Copy $out $fmt
 Open-Copy $out
 if($pages -ne $h.PageCount -or $text -cne $h.GetTextFile('TEXT','')){throw 'Reopen mismatch'}
 $after=Join-Path $tmp.FullName 'after.pdf'
 Save-Copy $after 'PDF'
 & $Python "$PSScriptRoot\layout.py" $before $after $spec
 if($LASTEXITCODE -ne 0){throw 'PDF verification failed'}
 if((Get-FileHash -LiteralPath $src).Hash -ne $hash){throw 'Source changed'}
 [IO.File]::Copy($out,$dst,$false)
 [IO.File]::Copy($after,$pdf,$false)
 Write-Output "Verified $dst"
}finally{
 try{if($h){try{$null=$h.Clear(1)}finally{$h.Quit()}}}
 finally{
  foreach($name in 'base.hwpx','edited.hwpx','before.pdf','after.pdf',"result.$fmt"){
   $file=Join-Path $tmp.FullName $name
   if(Test-Path -LiteralPath $file){Remove-Item -LiteralPath $file}
  }
  [IO.Directory]::Delete($tmp.FullName)
 }
}

