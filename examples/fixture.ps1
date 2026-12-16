$ErrorActionPreference='Stop'
$h=New-Object -ComObject HWPFrame.HwpObject
function Add-Value($v){
 $a=$h.CreateAction('InsertText')
 $s=$a.CreateSet()
 $a.GetDefault($s)
 $s.SetItem('Text',$v)
 $a.Execute($s)
}
try{
 $h.XHwpWindows.Item(0).Visible=$true
 Add-Value 'FORM [[title]]'
 $h.HAction.Run('BreakPara')
 $a=$h.CreateAction('TableCreate')
 $s=$a.CreateSet()
 $a.GetDefault($s)
 $s.SetItem('Rows',2)
 $s.SetItem('Cols',2)
 $s.SetItem('WidthType',2)
 $s.SetItem('HeightType',0)
 $a.Execute($s)
 Add-Value 'Name'
 $h.HAction.Run('TableRightCell')
 Add-Value '[[name]]'
 $h.HAction.Run('TableRightCell')
 Add-Value 'Status'
 $h.HAction.Run('TableRightCell')
 Add-Value 'Pending'
 $h.GetTextFile('TEXT','')
 foreach($f in 'HWP','HWPX','PDF'){
 $path=Join-Path $PWD "form.$f"
 if(Test-Path $path){throw $path}
 Write-Output $path
 $h.SaveAs($path,$f,'')
 }
}finally{$h.Clear(1);$h.Quit()}
