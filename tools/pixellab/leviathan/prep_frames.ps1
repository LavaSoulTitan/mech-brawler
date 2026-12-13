# Builds tools/pixellab/mech_leviathan/<folder>/frame_NNN.png from the concept-A takes, paints out the cuff
# markers, and writes marks.json: folder -> frame -> [x, y, angle] of the wrist cuff in source-frame pixels.
Add-Type -AssemblyName System.Drawing
$dst="D:\Workspace\KyleGame\mech-brawler-leviathan\tools\pixellab\mech_leviathan"
$anims="C:\temp\levA\z\x\Idle\animations"
$poses="D:\Workspace\KyleGame\mech-brawler-leviathan\tools\pixellab\leviathan\big\poses"
function IsM($p){ $p.A -ge 128 -and $p.R -gt 150 -and $p.G -lt 120 -and $p.B -gt 150 }
function IsG($p){ $p.A -ge 128 -and $p.G -gt 160 -and $p.R -lt 130 -and $p.B -lt 130 }
function Clean($b){
  # find marker pixels, then fill each from its non-marker neighbours (several passes, inside out)
  $todo=New-Object System.Collections.ArrayList
  for($y=0;$y -lt $b.Height;$y++){for($x=0;$x -lt $b.Width;$x++){$p=$b.GetPixel($x,$y);if((IsM $p) -or (IsG $p)){[void]$todo.Add(@($x,$y))}}}
  $bad=@{};foreach($t in $todo){$bad["$($t[0]),$($t[1])"]=1}
  for($pass=0;$pass -lt 6 -and $bad.Count -gt 0;$pass++){
    $fixed=@()
    foreach($k in @($bad.Keys)){$xy=$k.Split(',');$x=[int]$xy[0];$y=[int]$xy[1];$r=0;$g=0;$bl=0;$n=0
      foreach($dx in -1..1){foreach($dy in -1..1){$nx=$x+$dx;$ny=$y+$dy;if($nx -lt 0 -or $ny -lt 0 -or $nx -ge $b.Width -or $ny -ge $b.Height){continue};if($bad.ContainsKey("$nx,$ny")){continue};$q=$b.GetPixel($nx,$ny);if($q.A -lt 128){continue};$r+=$q.R;$g+=$q.G;$bl+=$q.B;$n++}}
      if($n -gt 0){$b.SetPixel($x,$y,[System.Drawing.Color]::FromArgb(255,[int]($r/$n),[int]($g/$n),[int]($bl/$n)));$fixed+=$k}}
    foreach($k in $fixed){$bad.Remove($k)}}
  return $todo.Count }
function Centroid($b,$pred,$near,$rad){$sx=0;$sy=0;$n=0
  for($y=0;$y -lt $b.Height;$y++){for($x=0;$x -lt $b.Width;$x++){$p=$b.GetPixel($x,$y);if(& $pred $p){if($near -and ([Math]::Abs($x-$near[0])+[Math]::Abs($y-$near[1])) -gt $rad){continue};$sx+=$x;$sy+=$y;$n++}}}
  if($n){return @(($sx/$n),($sy/$n),$n)}; return $null}
$marks=[ordered]@{}
foreach($a in 'idle','walk','jump','hurt'){
  $out="$dst\$a"; Remove-Item -Recurse -Force $out -ErrorAction SilentlyContinue; New-Item -ItemType Directory $out | Out-Null
  $m=[ordered]@{}
  foreach($f in Get-ChildItem "$anims\$a\east\*.png"|Sort-Object Name){
    $src=[System.Drawing.Bitmap]::FromFile($f.FullName);$b=New-Object System.Drawing.Bitmap $src;$src.Dispose()
    $i=[int]$f.BaseName.Substring(6)
    $c=Centroid $b ${function:IsM} $null 0
    if($c){$gc=Centroid $b ${function:IsG} @($c[0],$c[1]) 30
      $ang= if($gc){[Math]::Atan2($c[1]-$gc[1],$c[0]-$gc[0])}else{1.26}
      $m["$i"]=@([Math]::Round($c[0],1),[Math]::Round($c[1],1),[Math]::Round($ang,2))}
    $n=Clean $b; $b.Save(("$out\frame_{0:000}.png" -f $i)); $b.Dispose()
    "{0} {1}: mark {2}  cleaned {3}" -f $a,$i,($m["$i"] -join ','),$n }
  $marks[$a]=$m }
# the strike poses: drawn one by one from the approved picture (frame 0 = that picture); cuffs placed by eye on 8x zooms
$ip='D:\Workspace\KyleGame\mech-brawler-leviathan\tools\pixellab\leviathan\big\inpaint'
# fist back, half thrust, arm up and arm forward-up are inpainted (only the arm area regenerated) so the arm stays on the front shoulder
$order=@(@('base',125,131,1.26),@("$ip\back",122,129,1.25),@("$ip\half",121,92,0.0),@('thrust_full',150,80,0.0),@('cross',162,85,0.05),@("$ip\up21",121,25,-1.08),@("$ip\mid",139,35,-0.79),@('swing_low',135,138,1.1),@('smash_up',117,27,-1.57))
$out="$dst\poses"; Remove-Item -Recurse -Force $out -ErrorAction SilentlyContinue; New-Item -ItemType Directory $out | Out-Null
$m=[ordered]@{};$i=0
foreach($o in $order){$pp= if($o[0] -like '*\*'){"$($o[0]).png"}else{"$poses\$($o[0]).png"};$src=[System.Drawing.Bitmap]::FromFile($pp);$b=New-Object System.Drawing.Bitmap $src;$src.Dispose()
  $n=Clean $b;$b.Save(("$out\frame_{0:000}.png" -f $i));$b.Dispose();$m["$i"]=@($o[1],$o[2],$o[3]);"poses $i $($o[0]) cleaned $n";$i++}
$marks['poses']=$m
$marks | ConvertTo-Json -Depth 5 | Set-Content -Encoding ascii "$dst\marks.json"
