# Windows capability probe and experimental, user-triggered tactile pulse.
# Uses documented OS APIs only. No device settings or firmware are modified.
# Windows PowerShell 5.1; run with -STA for -Pulse.
[CmdletBinding()]
param([switch]$Pulse)
$ErrorActionPreference='Stop'
$source=@'
using System;
using System.Runtime.InteropServices;
public static class NospeakerWinTouchpad {
  [DllImport("user32.dll",SetLastError=true)]
  static extern bool SystemParametersInfoW(uint action,uint size,[In,Out] uint[] data,uint flags);
  public static uint[] Probe(){
    uint[] p=new uint[11]; p[0]=1;
    if(!SystemParametersInfoW(0xAE,44,p,0))
      throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
    return p;
  }
}
'@
if(-not ('NospeakerWinTouchpad' -as [type])){Add-Type -TypeDefinition $source}
$report=[ordered]@{platform='Windows';architecture=$(try { switch ((Get-CimInstance Win32_Processor | Select-Object -First 1).Architecture) {0 {'x86'} 9 {'x64'} 12 {'ARM64'} default {'unknown'}} } catch {'unknown'});build=[Environment]::OSVersion.Version.Build;precisionTouchpad=$null;touchpadFeedback=$null;clickForce=$null;maxContacts=$null;inputHapticsApi=$false;inputHapticsSupported=$null;hapticDevicePresent=$null;customFrequency=$false;errors=@()}
try{
  $p=[NospeakerWinTouchpad]::Probe()
  $report.precisionTouchpad=[bool]($p[3] -band 1)
  $report.touchpadFeedback=[bool]($p[3] -band 32)
  $report.clickForce=[bool]($p[3] -band 64)
  $report.maxContacts=$p[1]
}catch{$report.errors+=('Touchpad capability query: '+$_.Exception.Message)}
try{
  Add-Type -AssemblyName System.Runtime.WindowsRuntime
  $mgrType=[Windows.Devices.Haptics.InputHapticsManager,Windows.Devices.Haptics,ContentType=WindowsRuntime]
  $report.inputHapticsApi=$true
  $report.inputHapticsSupported=$mgrType::IsSupported()
  $report.hapticDevicePresent=$mgrType::IsHapticDevicePresent()
}catch{$report.errors+=('InputHapticsManager: '+$_.Exception.Message)}
$report | ConvertTo-Json -Depth 3
if(-not $Pulse){return}
if($report.touchpadFeedback -ne $true -or $report.hapticDevicePresent -ne $true -or $report.inputHapticsSupported -ne $true){
  throw 'No confirmed programmable Windows touchpad. No output command sent.'
}
if([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA'){
  throw 'Run Windows PowerShell with -STA for the interactive test.'
}
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
$wave=[Windows.Devices.Haptics.KnownSimpleHapticsControllerWaveforms,Windows.Devices.Haptics,ContentType=WindowsRuntime]
$win=New-Object Windows.Window
$win.Title='NO SPEAKER Windows touchpad pulse test'
$win.Width=470; $win.Height=230
$stack=New-Object Windows.Controls.StackPanel
$stack.Margin=New-Object Windows.Thickness(16)
$info=New-Object Windows.Controls.TextBlock
$info.Text='Move the pointer using the touchpad, then tap the button with the touchpad. One low-intensity click is requested. No audio is played.'
$info.TextWrapping='Wrap'
$button=New-Object Windows.Controls.Button
$button.Content='Test one pulse'; $button.Margin=New-Object Windows.Thickness(0,12,0,12)
$status=New-Object Windows.Controls.TextBlock
$status.TextWrapping='Wrap'
[void]$stack.Children.Add($info);[void]$stack.Children.Add($button);[void]$stack.Children.Add($status)
$win.Content=$stack
$button.Add_Click({
  try{
    $m=$mgrType::GetForCurrentThread()
    if($null -eq $m.CurrentHapticsController -or [string]$m.CurrentHapticsControllerDeviceType -ne 'Touchpad'){
      $status.Text='No touchpad controller routed to this window. No pulse sent.';return
    }
    $sent=$m.TrySendHapticWaveformForPlayCount($wave::Click,0,0.2,1,[TimeSpan]::Zero)
    $status.Text=if($sent){'OS accepted the pulse. Confirm whether you felt it.'}else{'OS rejected the pulse.'}
  }catch{$status.Text=$_.Exception.Message}
})
$win.Add_Closed({try{[void]$mgrType::GetForCurrentThread().TryStopFeedback()}catch{}})
[void]$win.ShowDialog()
