# The USB Speed Check window. usb_speed.ps1 does the reading. No admin rights, no internet.
param([string]$TestShot)   # only used for testing: save a picture of the window and close
$ErrorActionPreference = 'Stop'
trap { [Console]::Error.WriteLine(($_ | Out-String)); exit 1 }
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="USB Speed Check" Width="460" SizeToContent="Height" WindowStyle="None"
        AllowsTransparency="True" Background="Transparent" ResizeMode="NoResize"
        WindowStartupLocation="CenterScreen" FontFamily="Segoe UI" UseLayoutRounding="True">
  <Window.Resources>
    <Style x:Key="Pill" TargetType="Button">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="face" CornerRadius="20" Background="{TemplateBinding Background}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="face" Property="Opacity" Value="0.85"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="face" Property="Opacity" Value="0.7"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="face" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>
  <Border Margin="18" CornerRadius="22" Background="#FAFCFF" BorderBrush="#BBDCF6" BorderThickness="2">
    <Border.Effect><DropShadowEffect BlurRadius="22" ShadowDepth="4" Opacity="0.22" Color="#173F66"/></Border.Effect>
    <StackPanel>
      <Border x:Name="Top" CornerRadius="20,20,0,0" Background="#E0F0FF">
        <Grid>
          <Button x:Name="Close" Content="&#x2715;" HorizontalAlignment="Right" VerticalAlignment="Top"
                  Margin="0,10,10,0" Width="32" Height="32" Style="{StaticResource Pill}"
                  Background="Transparent" Foreground="#22598F" ToolTip="Close"/>
          <StackPanel Margin="24,28,24,18">
            <Image x:Name="Logo" Width="72" Height="72"/>
            <TextBlock Text="USB Speed Check" FontSize="28" FontWeight="Bold" Foreground="#22598F"
                       HorizontalAlignment="Center" Margin="0,10,0,0"/>
            <TextBlock Text="Dark blue is your speed now. Light blue is room to grow." FontSize="14" Foreground="#4A78A6"
                       HorizontalAlignment="Center"/>
          </StackPanel>
        </Grid>
      </Border>
      <StackPanel Margin="28,18,28,20">
        <StackPanel x:Name="Loading" Visibility="Collapsed" Margin="0,8,0,10">
          <Grid Width="240" Height="100">
            <Canvas>
            <Path Fill="#DCE6F0" Data="M4,50 a14,14 0 1,0 28,0 a14,14 0 1,0 -28,0 Z M196,35 L232,50 L196,65 Z M136,20 a11,11 0 1,0 22,0 a11,11 0 1,0 -22,0 Z M156,70 h20 v20 h-20 Z"/>
            <Path Stroke="#DCE6F0" StrokeThickness="8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round" Data="M18,50 L200,50 M62,50 L92,20 L142,20 M96,50 L126,80 L160,80"/>
            </Canvas>
            <Canvas x:Name="Fill">
            <Path Fill="#2A78D6" Data="M4,50 a14,14 0 1,0 28,0 a14,14 0 1,0 -28,0 Z M196,35 L232,50 L196,65 Z M136,20 a11,11 0 1,0 22,0 a11,11 0 1,0 -22,0 Z M156,70 h20 v20 h-20 Z"/>
            <Path Stroke="#2A78D6" StrokeThickness="8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round" Data="M18,50 L200,50 M62,50 L92,20 L142,20 M96,50 L126,80 L160,80"/>
              <Canvas.Clip><RectangleGeometry x:Name="FillClip" Rect="0,0,0,100"/></Canvas.Clip>
            </Canvas>
          </Grid>
        </StackPanel>
        <ScrollViewer MaxHeight="460" VerticalScrollBarVisibility="Auto">
          <StackPanel x:Name="List"/>
        </ScrollViewer>
        <TextBlock x:Name="Status" TextWrapping="Wrap" TextAlignment="Center" FontSize="13" Foreground="#55708A" Margin="0,4,0,0"/>
        <Button x:Name="Again" Content="Check again" Style="{StaticResource Pill}" Height="40" FontSize="14"
                Margin="80,14,80,0" Background="#2F75B8" Foreground="White"/>
        <TextBlock x:Name="About" FontSize="11" Foreground="#93A8BC" HorizontalAlignment="Center" Margin="0,12,0,-6"/>
      </StackPanel>
    </StackPanel>
  </Border>
</Window>
'@

$window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$shell = Add-Type -Name Shell -Namespace Speed -PassThru -MemberDefinition '[DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string id);'
[void]$shell::SetCurrentProcessExplicitAppUserModelID('UsbSpeedCheck')
$window.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([Uri](Join-Path $PSScriptRoot 'usbspeed.ico'), 'None', 'OnLoad')
$ui = @{}
foreach ($name in 'Top', 'Close', 'Logo', 'List', 'Status', 'Again', 'About', 'Loading', 'FillClip') { $ui[$name] = $window.FindName($name) }
$ui.Logo.Source = [Windows.Media.Imaging.BitmapFrame]::Create([Uri](Join-Path $PSScriptRoot 'icon.png'), 'None', 'OnLoad')

$exe = Join-Path $PSScriptRoot 'USB Speed Check.exe'
if (Test-Path $exe) {
    $v = [Diagnostics.FileVersionInfo]::GetVersionInfo($exe)
    $ui.About.Text = "Version $($v.FileMajorPart).$($v.FileMinorPart) by $($v.CompanyName)"
}
# installed: usb_speed.ps1 sits beside this file. In the repo: two folders up.
$scan = Join-Path $PSScriptRoot 'usb_speed.ps1'
if (-not (Test-Path $scan)) { $scan = Join-Path $PSScriptRoot '..\..\usb_speed.ps1' }

function Get-Brush($color) { (New-Object Windows.Media.BrushConverter).ConvertFromString($color) }
function New-Text($text, $size, $color) {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $text; $t.FontSize = $size; $t.TextWrapping = 'Wrap'; $t.Foreground = Get-Brush $color
    $t
}

function Format-Speed($mbps) { if ($mbps -ge 1000) { "$($mbps / 1000) Gbps" } else { "$mbps Mbps" } }

# one bar of four steps: dark blue = in use now, light blue = the device can also do this, gray = it cannot
function New-Meter($item) {
    $grid = New-Object Windows.Controls.Primitives.UniformGrid
    $grid.Columns = 4; $grid.Margin = '0,8,0,0'
    foreach ($step in 12, 480, 5000, 10000) {
        $fill, $word = if ($step -le $item.Now) { '#2A78D6', 'in use now' } elseif ($step -le $item.Max) { '#A9CBF3', 'possible, not in use' } else { '#E4E7EB', 'this device cannot do this' }
        $cell = New-Object Windows.Controls.StackPanel
        $cell.Margin = '0,0,2,0'; $cell.Background = Get-Brush 'Transparent'
        $cell.ToolTip = "$(Format-Speed $step): $word"
        $bar = New-Object Windows.Controls.Border
        $bar.Height = 12; $bar.CornerRadius = 3; $bar.Background = Get-Brush $fill
        $label = New-Text (Format-Speed $step) 10.5 '#66727F'
        $label.HorizontalAlignment = 'Center'; $label.Margin = '0,3,0,0'
        if ($step -eq $item.Now) { $label.FontWeight = 'Bold'; $label.FontSize = 12; $label.Foreground = Get-Brush '#1C5CAB' }
        [void]$cell.Children.Add($bar); [void]$cell.Children.Add($label)
        [void]$grid.Children.Add($cell)
    }
    $grid
}

function Add-Row($item) {
    if ($item.CanGoFaster) {
        $badge = "$([char]0x25B2) Could be faster"; $badgeBack = '#FDEBC2'; $badgeText = '#6B4A00'
        $tip = if ($item.PortUsb3 -eq $false) { 'This port is the slower kind. Move it to a port marked SS.' }
        elseif ($item.PortUsb3) { "Your port can do USB 3, so try a cable labeled $(Format-Speed $item.Max)." }
        else { "Try a cable labeled $(Format-Speed $item.Max) and a port marked SS." }
    }
    elseif ($item.IsDrive -and $item.Now -lt 5000) {
        # the drive is the slow part, not the computer
        $badge = "Drive at its limit"; $badgeBack = '#E3EEFB'; $badgeText = '#1C4F8F'
        $tip = if ($item.PortUsb3) { 'This drive is at its limit. Your port can go faster with a USB 3 drive.' }
        else { 'This drive is at its limit. A USB 3 drive in a port marked SS would be faster.' }
    }
    else {
        $badge = "$([char]0x2713) At its best"; $badgeBack = '#D9F2D9'; $badgeText = '#0B5A0B'
        $tip = if ($item.Now -le 12) { 'Normal for mice, keyboards and the like. Nothing to change.' } else { 'Nothing to change.' }
    }
    $card = New-Object Windows.Controls.Border
    $card.CornerRadius = 12; $card.BorderThickness = 1; $card.Margin = '0,0,0,10'; $card.Padding = '14,10'
    $card.Background = Get-Brush '#FFFFFF'; $card.BorderBrush = Get-Brush '#DCE6F0'
    $stack = New-Object Windows.Controls.StackPanel

    $head = New-Object Windows.Controls.DockPanel
    $pill = New-Object Windows.Controls.Border
    $pill.CornerRadius = 9; $pill.Padding = '8,2'; $pill.Background = Get-Brush $badgeBack; $pill.VerticalAlignment = 'Top'
    $pill.Child = New-Text $badge 11.5 $badgeText
    [Windows.Controls.DockPanel]::SetDock($pill, 'Right')
    $name = New-Text ($item.Device -replace '_', ' ') 15 '#1F2D3A'
    $name.FontWeight = 'SemiBold'
    [void]$head.Children.Add($pill); [void]$head.Children.Add($name)

    # the speed you are getting now is the big number; the most it could do sits quietly beside it
    $numbers = New-Object Windows.Controls.TextBlock
    $numbers.Margin = '0,2,0,0'
    foreach ($bit in @(('NOW  ', 12, '#55606B', 'Bold'), ((Format-Speed $item.Now), 30, '#1C5CAB', 'Bold'), ("    max $(Format-Speed $item.Max)", 13, '#66727F', 'Normal'))) {
        $run = New-Object Windows.Documents.Run $bit[0]
        $run.FontSize = $bit[1]; $run.Foreground = Get-Brush $bit[2]; $run.FontWeight = $bit[3]
        [void]$numbers.Inlines.Add($run)
    }
    $advice = New-Text $tip 12 '#55606B'
    $advice.Margin = '0,6,0,0'
    foreach ($part in $head, $numbers, (New-Meter $item), $advice) { [void]$stack.Children.Add($part) }
    $card.Child = $stack
    [void]$ui.List.Children.Add($card)
}

function Wait-Screen { $window.Dispatcher.Invoke([action] {}, 'ApplicationIdle') }

# the USB symbol fills up like a loading bar while the check runs in the background
function Set-Fill([double]$to, [int]$ms) {
    $anim = New-Object Windows.Media.Animation.RectAnimation
    $anim.To = New-Object Windows.Rect 0, 0, (240 * $to), 100
    $anim.Duration = [TimeSpan]::FromMilliseconds($ms)
    $ease = New-Object Windows.Media.Animation.SineEase
    $ease.EasingMode = 'EaseInOut'
    $anim.EasingFunction = $ease
    $ui.FillClip.BeginAnimation([Windows.Media.RectangleGeometry]::RectProperty, $anim)
}

function Update-List {
    $ui.Again.IsEnabled = $false
    $ui.List.Children.Clear()
    $ui.Status.Text = 'Checking your USB ports...'
    $ui.Loading.Visibility = 'Visible'
    $ui.FillClip.BeginAnimation([Windows.Media.RectangleGeometry]::RectProperty, $null)
    $ui.FillClip.Rect = New-Object Windows.Rect 0, 0, 0, 100
    Set-Fill 0.9 2200

    # the window keeps animating because the reading happens on another thread
    $script:job = [PowerShell]::Create()
    [void]$script:job.AddScript('param($scan) $ErrorActionPreference = ''Stop''; $UsbSpeedRaw = $true; & $scan').AddArgument($scan)
    $script:running = $script:job.BeginInvoke()
    $script:clock = [Diagnostics.Stopwatch]::StartNew()
    $script:doneAt = $null
    $timer.Start()
}

function Show-Result {
    try {
        $found = @($script:job.EndInvoke($script:running) | Sort-Object @{ e = 'CanGoFaster'; Descending = $true }, Device)
        foreach ($item in $found) { Add-Row $item }
        $ui.Status.Text = if ($found) { 'Built-in parts, like a webcam, are not listed.' } else { 'Nothing is plugged in. Plug something in, then press Check again.' }
    }
    catch {
        $folder = Join-Path $env:LOCALAPPDATA 'UsbSpeedCheck'
        New-Item -ItemType Directory -Force $folder | Out-Null
        Add-Content (Join-Path $folder 'error.log') "$(Get-Date) $($_ | Out-String)"
        $ui.Status.Text = "That did not work: $($_.Exception.Message)"
    }
    $script:job.Dispose()
    $ui.Loading.Visibility = 'Collapsed'
    $ui.Again.IsEnabled = $true
}

$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(80)
$timer.Add_Tick({
    if (-not $script:running.IsCompleted -or $script:clock.ElapsedMilliseconds -lt 1400) { return }
    if ($null -eq $script:doneAt) { $script:doneAt = $script:clock.ElapsedMilliseconds; Set-Fill 1 350; return }
    if ($script:clock.ElapsedMilliseconds - $script:doneAt -lt 600) { return }   # a moment to enjoy the full symbol
    $timer.Stop()
    Show-Result
})

$ui.Again.Add_Click({ Update-List })
$ui.Close.Add_Click({ $window.Close() })
$ui.Top.Add_MouseLeftButtonDown({ $window.DragMove() })
$window.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Escape') { $window.Close() } })

if ($TestShot) {
    function Wait-For($ms) {
        $frame = New-Object Windows.Threading.DispatcherFrame
        $wait = New-Object Windows.Threading.DispatcherTimer
        $wait.Interval = [TimeSpan]::FromMilliseconds($ms)
        $wait.Add_Tick({ $wait.Stop(); $frame.Continue = $false }.GetNewClosure())
        $wait.Start()
        [Windows.Threading.Dispatcher]::PushFrame($frame)
    }
    function Save-Shot($file) {
        $window.UpdateLayout(); Wait-Screen
        $shot = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$window.ActualWidth), ([int]$window.ActualHeight), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
        $shot.Render($window)
        $png = New-Object Windows.Media.Imaging.PngBitmapEncoder
        $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($shot))
        $stream = [IO.File]::Create($file); $png.Save($stream); $stream.Close()
    }
    $window.Show()
    Update-List
    Wait-For 900; Save-Shot ($TestShot -replace '\.png$', '_loading.png')
    while ($timer.IsEnabled) { Wait-For 200 }
    Save-Shot $TestShot
    $window.Close()
    return
}

$window.Add_ContentRendered({ Update-List })
[void]$window.ShowDialog()
