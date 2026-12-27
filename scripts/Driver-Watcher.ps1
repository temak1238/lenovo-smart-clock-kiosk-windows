# Assigns Google's signed USB driver to the clock whenever it shows up without a driver.
# Only for two USB IDs: 0BB4:0C01 (fastboot) and 0E8D:2001 (high-speed mode during the backup).
# Needs administrator rights. Start it with 1-Driver-Watcher.cmd.
param([int]$Minutes = 360)
$inf = Join-Path (Split-Path $PSScriptRoot -Parent) 'driver\usb_driver\android_winusb.inf'
if (-not (Test-Path $inf)) { Write-Host 'Driver not found. Run 0-Setup.cmd first.' -ForegroundColor Red; return }
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices; using System.ComponentModel;
public static class DrvAssign {
 [StructLayout(LayoutKind.Sequential)] public struct DEVINFO { public int cb; public Guid cls; public uint inst; public IntPtr res; }
 [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)] public struct DRVINFO { public int cb; public uint type; public IntPtr res; [MarshalAs(UnmanagedType.ByValTStr,SizeConst=256)] public string desc; [MarshalAs(UnmanagedType.ByValTStr,SizeConst=256)] public string mfg; [MarshalAs(UnmanagedType.ByValTStr,SizeConst=256)] public string prov; public uint dlo; public uint dhi; public ulong ver; }
 [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)] public struct PARAMS { public int cb; public uint flags; public uint flagsEx; public IntPtr hwnd; public IntPtr h; public IntPtr ctx; public IntPtr q; public IntPtr cres; public uint res; [MarshalAs(UnmanagedType.ByValTStr,SizeConst=260)] public string path; }
 [DllImport("setupapi",SetLastError=true)] static extern IntPtr SetupDiCreateDeviceInfoList(IntPtr g, IntPtr h);
 [DllImport("setupapi",SetLastError=true,CharSet=CharSet.Unicode,EntryPoint="SetupDiOpenDeviceInfoW")] static extern bool Open(IntPtr s,string id,IntPtr h,uint f,ref DEVINFO d);
 [DllImport("setupapi",SetLastError=true,CharSet=CharSet.Unicode,EntryPoint="SetupDiSetDeviceRegistryPropertyW")] static extern bool SetProp(IntPtr s,ref DEVINFO d,uint p,byte[] b,int n);
 [DllImport("setupapi",SetLastError=true,CharSet=CharSet.Unicode,EntryPoint="SetupDiGetDeviceInstallParamsW")] static extern bool GetP(IntPtr s,ref DEVINFO d,ref PARAMS p);
 [DllImport("setupapi",SetLastError=true,CharSet=CharSet.Unicode,EntryPoint="SetupDiSetDeviceInstallParamsW")] static extern bool SetP(IntPtr s,ref DEVINFO d,ref PARAMS p);
 [DllImport("setupapi",SetLastError=true)] static extern bool SetupDiBuildDriverInfoList(IntPtr s,ref DEVINFO d,uint t);
 [DllImport("setupapi",SetLastError=true,CharSet=CharSet.Unicode,EntryPoint="SetupDiEnumDriverInfoW")] static extern bool Enum(IntPtr s,ref DEVINFO d,uint t,uint i,ref DRVINFO r);
 [DllImport("setupapi",SetLastError=true)] static extern bool SetupDiDestroyDeviceInfoList(IntPtr s);
 [DllImport("newdev",SetLastError=true)] static extern bool DiInstallDevice(IntPtr h,IntPtr s,ref DEVINFO d,ref DRVINFO r,uint f,out bool reboot);
 static void Chk(bool ok,string w){ if(!ok){ int e=Marshal.GetLastWin32Error(); throw new Exception(w+": 0x"+e.ToString("X")+" "+new Win32Exception(e).Message);} }
 public static string Run(string id,string inf,string cls,string want){
  IntPtr s=SetupDiCreateDeviceInfoList(IntPtr.Zero,IntPtr.Zero); try{
   var d=new DEVINFO(); d.cb=Marshal.SizeOf(d); Chk(Open(s,id,IntPtr.Zero,0,ref d),"Open");
   var b=System.Text.Encoding.Unicode.GetBytes(cls+"\0"); Chk(SetProp(s,ref d,8,b,b.Length),"ClassGuid");
   var p=new PARAMS(); p.cb=Marshal.SizeOf(p); Chk(GetP(s,ref d,ref p),"GetParams"); p.flags|=0x10000; p.flagsEx|=0x800; p.path=inf; Chk(SetP(s,ref d,ref p),"SetParams");
   Chk(SetupDiBuildDriverInfoList(s,ref d,1),"BuildList"); string seen="";
   for(uint i=0;;i++){ var r=new DRVINFO(); r.cb=Marshal.SizeOf(r); if(!Enum(s,ref d,1,i,ref r)) break; seen+=r.desc+"; ";
    if(r.desc==want){ bool rb; Chk(DiInstallDevice(IntPtr.Zero,s,ref d,ref r,0,out rb),"DiInstallDevice"); return "driver assigned: "+r.desc+" ("+r.prov+"), restart needed: "+rb; } }
   return "driver not found, list: "+seen; } finally { SetupDiDestroyDeviceInfoList(s); } } }
"@
pnputil.exe /add-driver "$inf" | Out-Null
Write-Host 'Watching for the clock. Keep this window open until the conversion is finished.'
$last = ''; $end = (Get-Date).AddMinutes($Minutes)
while ((Get-Date) -lt $end) {
  $d = @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -match '^USB\\VID_(0BB4&PID_0C01|0E8D&PID_(0003|2000|2001))\\' })
  $j = ($d | ForEach-Object { $_.InstanceId.Substring(4,17) + ' Status ' + $_.Status }) -join ' | '
  if ($j -ne $last) { Write-Host ((Get-Date -Format HH:mm:ss) + '  ' + $(if ($j) { $j } else { 'no clock visible on USB' })); $last = $j }
  foreach ($x in $d) {
    if ($x.InstanceId -match 'VID_(0BB4&PID_0C01|0E8D&PID_2001)' -and $x.ConfigManagerErrorCode -eq 28) {
      try { Write-Host ('          ' + [DrvAssign]::Run($x.InstanceId, $inf, '{3F966BD9-FA04-4EC5-991C-D326973B5128}', 'Android Bootloader Interface')) }
      catch { Write-Host ('          ERROR: ' + $_.Exception.Message) }
    }
  }
  Start-Sleep -Milliseconds 700
}