# Windows PowerShell 5.1 - Cura / Marlin recovery wizard. No printer connection.
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$ErrorActionPreference='Stop'
Write-Host 'Ender Recovery Wizard - starting' -ForegroundColor Cyan
$script:owner = New-Object Windows.Forms.Form
$owner.Text = 'Ender Recovery Wizard'
$owner.StartPosition = 'CenterScreen'
$owner.Size = New-Object Drawing.Size(420,100)
$owner.TopMost = $true
$owner.ShowInTaskbar = $true
$owner.Show()
$owner.Activate()
[Windows.Forms.Application]::DoEvents()
function Stage($s){ Write-Host $s -ForegroundColor Cyan; $owner.Text = ($s -split ' - ',2)[0]; $owner.Activate(); [Windows.Forms.Application]::DoEvents() }

$ci=[Globalization.CultureInfo]::InvariantCulture
function Num($s){ [double]::Parse($s,$ci) }
function Fmt($n){ ([double]$n).ToString('0.#####',$ci) }
function Msg($s){ Stage $s; [void][Windows.Forms.MessageBox]::Show($owner,$s,'Ender recovery') }
function ShowCompletion($message){
 Stage $message
 $f=New-Object Windows.Forms.Form
 $f.Text='Recovery G-code generated successfully'
 $f.StartPosition='CenterParent'; $f.TopMost=$true
 $f.ClientSize=New-Object Drawing.Size(620,310)
 $f.FormBorderStyle='FixedDialog'; $f.MaximizeBox=$false; $f.MinimizeBox=$false
 $l=New-Object Windows.Forms.TextBox
 $l.Multiline=$true; $l.ReadOnly=$true; $l.ScrollBars='Vertical'; $l.SetBounds(15,15,590,185); $l.Text=$message
 $support=New-Object Windows.Forms.Label
 $support.SetBounds(15,210,590,42)
 $support.Text='Did this tool help save your print? Consider supporting future free software projects with an optional donation.'
 $donate=New-Object Windows.Forms.Button
 $donate.Text='Buy me a coffee (Ko-fi)'; $donate.SetBounds(15,265,220,32)
 $donate.Add_Click({try {Start-Process 'https://ko-fi.com/tommyz23' -ErrorAction Stop} catch {[void][Windows.Forms.MessageBox]::Show('Visit https://ko-fi.com/tommyz23 in your browser.','Ko-fi')}})
 $close=New-Object Windows.Forms.Button
 $close.Text='Close'; $close.SetBounds(505,265,100,32); $close.DialogResult='OK'
 $f.Controls.AddRange(@($l,$support,$donate,$close)); $f.AcceptButton=$close; $f.CancelButton=$close
 try {[void]$f.ShowDialog($owner)} finally {$f.Dispose()}
}
function Ask($s){ Stage $s; [Windows.Forms.MessageBox]::Show($owner,$s,'Ender recovery','YesNo','Warning') -eq 'Yes' }
Add-Type -AssemblyName Microsoft.VisualBasic
function ReadNumber($prompt,$default=''){ Stage $prompt; $f=New-Object Windows.Forms.Form; $f.Text=($prompt -split ' - ',2)[0]; $f.Size=New-Object Drawing.Size(520,180); $f.StartPosition='CenterParent'; $f.TopMost=$true; $l=New-Object Windows.Forms.Label; $l.SetBounds(12,12,480,45); $l.Text=$prompt; $t=New-Object Windows.Forms.TextBox; $t.SetBounds(12,60,480,25); $t.Text=[string]$default; $b=New-Object Windows.Forms.Button; $b.Text='OK'; $b.SetBounds(320,95,80,28); $b.DialogResult='OK'; $c=New-Object Windows.Forms.Button; $c.Text='Cancel'; $c.SetBounds(410,95,80,28); $c.DialogResult='Cancel'; $f.Controls.AddRange(@($l,$t,$b,$c)); $f.AcceptButton=$b; $f.CancelButton=$c; $result=$f.ShowDialog($owner); $v=$t.Text; $f.Dispose(); if($result -ne 'OK'){throw 'Cancelled.'}; if(!$v){throw 'Cancelled.'}; Num $v }
# Modeless progress window; pump messages periodically during streaming.
function StartProgress($stage){
 Stage $stage
 $script:cancelled=$false
 $script:clock=[Diagnostics.Stopwatch]::StartNew()
 $script:progressForm=New-Object Windows.Forms.Form
 $progressForm.Text='Ender Recovery - Processing'; $progressForm.Width=520; $progressForm.Height=180
 $progressForm.StartPosition='CenterScreen'; $progressForm.TopMost=$true
 $script:status=New-Object Windows.Forms.Label
 $status.SetBounds(15,15,470,45); $status.Text=$stage
 $script:bar=New-Object Windows.Forms.ProgressBar
 $bar.SetBounds(15,65,470,22)
 $cancel=New-Object Windows.Forms.Button
 $cancel.Text='Cancel'; $cancel.SetBounds(390,95,95,28)
 $cancel.Add_Click({$script:cancelled=$true})
 $progressForm.Add_FormClosing({param($sender,$eventArgs) $script:cancelled=$true; $eventArgs.Cancel=$true})
 $progressForm.Controls.AddRange(@($status,$bar,$cancel))
 $progressForm.Show($owner); [Windows.Forms.Application]::DoEvents()
}
function UpdateProgress($stage,$reader,$layer){
 $percent=[int][math]::Min(100,100.0*$reader.BaseStream.Position/$reader.BaseStream.Length)
 $bar.Value=$percent
 $status.Text="$stage - $percent%`r`nLayer: $layer | Elapsed: $($clock.Elapsed.ToString('hh\:mm\:ss'))"
 Write-Progress -Activity $stage -Status "Layer $layer" -PercentComplete $percent
 [Windows.Forms.Application]::DoEvents()
 if($script:cancelled){throw 'Cancelled by user.'}
}
function EndProgress{
 if($script:progressForm){$script:progressForm.Hide();$script:progressForm.Dispose();$script:progressForm=$null}
 Write-Progress -Activity 'Recovery' -Completed
}
try {
$d=New-Object Windows.Forms.OpenFileDialog
$d.Filter='G-code (*.gcode)|*.gcode'
$d.Title='Step 1 of 12 - Select ORIGINAL Cura G-code'
Stage $d.Title
if($d.ShowDialog($owner) -ne 'OK'){return}
$src=$d.FileName
Write-Host "Selected: $src"
if(!(Ask 'Step 2 of 12 - Prepare printer. Clear the clog, confirm extrusion, and leave the print firmly attached. Stop the failed job. Do not home or restart. With the nozzle cool, position it just above the highest intact layer using the printer controls. Ready?')){return}
$top=ReadNumber 'Step 3 of 12 - Enter top-of-print Z reading (example: -17.3).'
if(!(Ask "Step 4 of 12 - Measure the bed:`n`nTo measure the bed:`n1. Raise Z until the entire print head clears the print.`n2. Use Motion > Move Axis > Move X / Move Y to reach an empty area of the build plate.`n3. Select Move Z and lower the nozzle carefully.`n4. Near the bed, use 0.1 mm increments until the cool nozzle just touches the bed.`n5. Note the displayed Z coordinate (including the minus sign).`n`nDo not Auto Home, reset coordinates, force motion or bypass limits.`n`nDid you complete these steps without skipped steps or a reset?")){return}
$bed=ReadNumber 'Step 5 of 12 - Enter bed Z reading (example: -216.9).'
$height=[math]::Round($top-$bed,3)
if($height -le 0){throw 'Invalid height: top must be above bed.'}
# Stream original file and capture modal state at each Cura layer marker.
$layers=New-Object 'System.Collections.Generic.List[object]'
$x=$null;$y=$null;$z=$null;$e=0.0;$fan=0;$hot=0;$bedTemp=0;$feed=0;$abs=$true;$absE=$true;$seen=$false;$lineNo=0
StartProgress 'Step 6 of 12 - Scanning original G-code'
$r=[IO.File]::OpenText($src)
$currentLayer=0
try { while(($line=$r.ReadLine()) -ne $null){
 $lineNo++
 if(($lineNo % 2000) -eq 0){UpdateProgress 'Step 6 of 12 - Scanning original G-code' $r $currentLayer}
 if($line -match '^;LAYER:(\d+)\s*$'){
  $currentLayer=[int]$Matches[1]
  $seen=$true
  if($null -ne $z -and $null -ne $x -and $null -ne $y){$layers.Add([pscustomobject]@{Layer=[int]$Matches[1];Z=$z;X=$x;Y=$y;E=$e;Fan=$fan;Hot=$hot;Bed=$bedTemp;Feed=$feed;Line=$lineNo;Absolute=($abs -and $absE)})}
 }
 $cmd=($line -split ';',2)[0].Trim()
 if(!$cmd){continue}
 if($cmd -match '^G(0|1)(?:\s|$)'){
  foreach($m in [regex]::Matches($cmd,'(?:^|\s)([XYZEF])(-?\d+(?:\.\d+)?)')){
   $v=Num $m.Groups[2].Value
   switch($m.Groups[1].Value){'X'{$x=$v};'Y'{$y=$v};'Z'{$z=$v};'E'{$e=$v};'F'{$feed=$v}}
  }
 } elseif($cmd -match '^G92\s+E(-?\d+(?:\.\d+)?)'){$e=Num $Matches[1]}
 elseif($cmd -match '^M(?:104|109)\s+S(\d+)'){$hot=[int]$Matches[1]}
 elseif($cmd -match '^M(?:140|190)\s+S(\d+)'){$bedTemp=[int]$Matches[1]}
 elseif($cmd -match '^M106\s+S(\d+)'){$fan=[int]$Matches[1]}
 elseif($cmd -match '^M107\b'){$fan=0}
 elseif($cmd -match '^G90\b'){$abs=$true;$absE=$true}
 elseif($cmd -match '^G91\b'){$abs=$false;$absE=$false}
 elseif($cmd -match '^M82\b'){$absE=$true}
 elseif($cmd -match '^M83\b'){$absE=$false}
 }} finally {$r.Dispose();EndProgress}
if($layers.Count -lt 2){throw 'Unsupported file: expected Cura layer markers.'}
# Cura layer zero may have a startup Z; only use later markers.
$candidates=@($layers | Where-Object {$_.Layer -gt 0 -and $_.Z -gt ($height+0.0001)} | Sort-Object Z)
if(!$candidates.Count){throw 'No remaining layer above measured height.'}
$p=$candidates[0]
if(!$p.Absolute -or $p.Hot -le 0 -or $p.Feed -le 0){throw 'Unsupported modal state at restart.'}
$gap=$p.Z-$height
if($gap -gt 0.35 -or $gap -lt 0.05){throw "Restart gap $(Fmt $gap) mm is questionable. Recheck measurement and layer height."}
$maxZ=ReadNumber 'Step 7 of 12 - Enter your printer maximum usable Z height in mm (Ender-3 default: 250 mm; verify for your machine).' '250'
$lift=$height+5
if($lift -gt $maxZ -or $p.Z -gt $maxZ){throw 'Insufficient Z clearance.'}
if(!(Ask "Step 8 of 12 - Review recovery`nMeasured height: $(Fmt $height) mm`nRestart layer: $($p.Layer), Z $(Fmt $p.Z) mm`nGap: $(Fmt $gap) mm`nNozzle: $($p.Hot) C; bed: $($p.Bed) C.`nConfirm this is a standard single-extruder Cura/Marlin file with absolute XYZ and E, and the selected layer is correct. Continue?")){return}
$s=New-Object Windows.Forms.SaveFileDialog
$s.Title='Step 9 of 12 - Save recovery G-code'
$s.Filter='G-code (*.gcode)|*.gcode';$s.FileName= 'RECOVERY_Z'+(Fmt $p.Z)+'.gcode';$s.InitialDirectory=[IO.Path]::GetDirectoryName($src)
Stage $s.Title
if($s.ShowDialog($owner) -ne 'OK'){return}
if([IO.Path]::GetFullPath($s.FileName) -eq [IO.Path]::GetFullPath($src)){throw 'Do not overwrite the original.'}
# Validate remaining body before writing. Reject unfamiliar coordinate-changing commands.
StartProgress 'Step 10 of 12 - Validating remaining G-code'
$r=[IO.File]::OpenText($src);$n=0
try {while(($line=$r.ReadLine()) -ne $null){$n++;if(($n % 2000) -eq 0){UpdateProgress 'Step 10 of 12 - Validating remaining G-code' $r $p.Layer};if($n -lt $p.Line){continue};$cmd=($line -split ';',2)[0].Trim();if($cmd -and $cmd -notmatch '^(?:G[01]|G90|G91|G92\s+E-?\d+(?:\.\d+)?\s*$|M(?:82|84|104|105|106|107|109|140|190))(?:\s|$)'){throw "Unsupported remaining command at line ${n}: $cmd"}}}finally{$r.Dispose();EndProgress}
# Return to reference before printing. No automatic motion from this PC.
if(!(Ask "Step 11 of 12 - Restore reference. Raise the nozzle using the printer controls back to displayed Z $(Fmt $top). Keep XY in the empty area. Confirm no skipped steps, no reset, and clear XY homing path at physical Z $(Fmt $lift). Confirm firmware permits unhomed Z movement and XY-only homing does not move Z unexpectedly. Ready to generate?")){return}
$header=@('; Recovery: physical Z reference must match measured top','G90','M82',"G92 Z$(Fmt $height)","G1 Z$(Fmt $lift) F300",'G28 X Y','M420 S0',"G1 Z$(Fmt $lift) F300","M140 S$($p.Bed)","M190 S$($p.Bed)","M104 S$($p.Hot)","M109 S$($p.Hot)","M106 S$($p.Fan)","G1 X$(Fmt $p.X) Y$(Fmt $p.Y) F3000","G1 Z$(Fmt $p.Z) F300",'M82',"G92 E$(Fmt $p.E)","G1 F$(Fmt $p.Feed)")
StartProgress 'Step 12 of 12 - Writing recovery file'
$tmp=$s.FileName+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
$r=[IO.File]::OpenText($src);$w=New-Object IO.StreamWriter($tmp,$false,[Text.Encoding]::ASCII)
try {foreach($h in $header){$w.WriteLine($h)};$n=0;while(($line=$r.ReadLine()) -ne $null){$n++;if(($n % 2000) -eq 0){UpdateProgress 'Step 12 of 12 - Writing recovery file' $r $p.Layer};if($n -ge $p.Line){$w.WriteLine($line)}}}finally{$r.Dispose();$w.Dispose();EndProgress}
Move-Item -LiteralPath $tmp -Destination $s.FileName -Force
$tmp=$null
ShowCompletion "Step 12 of 12 - Complete`nSaved: $($s.FileName)`n`nReview startup commands before use. Keep the physical Z reference unchanged. Copy to SD and start as a NEW print, not Resume. Watch the lift and XY homing; stop immediately if motion is wrong. Bed leveling is disabled, so first-layer clearance must be checked."
}catch{EndProgress; if($tmp -and (Test-Path -LiteralPath $tmp)){Remove-Item -LiteralPath $tmp -Force}; Msg $_.Exception.Message}

finally { if($owner){$owner.Dispose()} }
