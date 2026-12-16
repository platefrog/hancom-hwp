param(
 [Parameter(Mandatory)][string]$Source,
 [Parameter(Mandatory)][string]$Destination,
 [Parameter(Mandatory)][string]$Changes,
 [switch]$Pdf
)
$ErrorActionPreference='Stop'
$src=(Get-Item -LiteralPath $Source).FullName
$dst=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
$pdfPath=[IO.Path]::ChangeExtension($dst,'pdf')
$fmt=[IO.Path]::GetExtension($dst).TrimStart('.').ToUpperInvariant()
if($src -notmatch '\.hwpx?$' -or $fmt -notin 'HWP','HWPX'){throw 'Expected HWP or HWPX'}
if((Test-Path -LiteralPath $dst) -or ($Pdf -and (Test-Path -LiteralPath $pdfPath))){throw 'Output exists'}
$items=@(Get-Content -LiteralPath $Changes -Encoding UTF8 -Raw | ConvertFrom-Json)
if(!$items.Count){throw 'Empty changes'}
$hash=(Get-FileHash -LiteralPath $src).Hash
$h=New-Object -ComObject HWPFrame.HwpObject
function Read-Form([string]$file){
 if(!$h.Open($file,'','')){throw 'Open failed'}
 return [string]$h.GetTextFile('TEXT','')
}
try{
 $h.XHwpWindows.Item(0).Visible=$true
 $expected=Read-Form $src
 $pages=$h.PageCount
 foreach($item in $items){
  $old=$item.find
  $new=$item.replace
  if($old -isnot [string] -or !$old.Trim() -or $new -isnot [string] -or ($old+$new) -match '[\x00-\x1f]'){throw 'Use single-line strings'}
  if([regex]::Matches($expected,[regex]::Escape($old)).Count -ne 1){throw 'Expected one literal match'}
  $expected=$expected.Replace($old,$new)
  $null=$h.HAction.Run('MoveDocBegin')
  $a=$h.CreateAction('AllReplace')
  $s=$a.CreateSet()
  $null=$a.GetDefault($s)
  $opts=@{FindString=$old;ReplaceString=$new;IgnoreMessage=1;Direction=2;MatchCase=1;SeveralWords=0;UseWildCards=0;FindRegExp=0;WholeWordOnly=0;FindJaso=0}
  foreach($k in $opts.Keys){$null=$s.SetItem($k,$opts[$k])}
  $null=$a.Execute($s)
  if($h.GetTextFile('TEXT','') -cne $expected){throw 'Unexpected edit'}
 }
 if(!$h.SaveAs($dst,$fmt,'')){throw 'Save failed'}
 $null=$h.Clear(1)
 if((Read-Form $dst) -cne $expected){throw 'Reopen text mismatch'}
 if($pages -ne $h.PageCount){throw 'Page count changed'}
 if($Pdf){
  if(!$h.SaveAs($pdfPath,'PDF','')){throw 'PDF failed'}
  if([Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($pdfPath),0,5) -ne '%PDF-'){throw 'Bad PDF'}
 }
 if((Get-FileHash -LiteralPath $src).Hash -ne $hash){throw 'Source changed'}
 [pscustomobject]@{File=$dst;Pages=$pages;Edits=$items.Count;Reopened=$true;PDF=$Pdf.IsPresent;SourceSHA256=$hash}
}finally{try{$null=$h.Clear(1)}finally{$h.Quit()}}
