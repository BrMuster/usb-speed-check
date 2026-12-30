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
            <TextBlock Text="How fast is each thing you plugged in?" FontSize="14" Foreground="#4A78A6"
                       HorizontalAlignment="Center"/>
          </StackPanel>
        </Grid>
      </Border>
      <StackPanel Margin="28,18,28,20">
        <ScrollViewer MaxHeight="400" VerticalScrollBarVisibility="Auto">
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
foreach ($name in 'Top', 'Close', 'Logo', 'List', 'Status', 'Again', 'About') { $ui[$name] = $window.FindName($name) }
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

function Add-Row($item) {
    # back, edge, text, short label, explanation
    $look = if ($item.CanGoFaster) { '#FFF4E0', '#F3D29B', '#8A5A10', 'Could be faster', 'Try a USB 3 cable and a port marked SS.' }
    elseif ($item.Speed -like 'USB 3*') { '#E2F7EA', '#AEDFC0', '#1E6650', 'Fast', 'Running at USB 3 speed.' }
    elseif ($item.Speed -like 'USB 2*') { '#EEF4FB', '#CFE0F2', '#22598F', 'Normal', 'USB 2.0 speed.' }
    else { '#F4F5F7', '#DFE3E8', '#66727F', 'Basic', 'Slow is normal for mice, keyboards and the like.' }
    $card = New-Object Windows.Controls.Border
    $card.CornerRadius = 12; $card.BorderThickness = 1; $card.Margin = '0,0,0,10'; $card.Padding = '14,10'
    $card.Background = Get-Brush $look[0]; $card.BorderBrush = Get-Brush $look[1]
    $stack = New-Object Windows.Controls.StackPanel
    $head = New-Text ($item.Device -replace '_', ' ') 15 '#1F2D3A'
    $head.FontWeight = 'SemiBold'
    $label = New-Text "$($look[3]): $($item.Speed -replace ' - this device CAN go faster|, normal for mice and keyboards', '')" 13 $look[2]
    $label.FontWeight = 'SemiBold'
    foreach ($line in $head, $label, (New-Text $look[4] 12 '#66727F')) { [void]$stack.Children.Add($line) }
    $card.Child = $stack
    [void]$ui.List.Children.Add($card)
}

function Wait-Screen { $window.Dispatcher.Invoke([action] {}, 'ApplicationIdle') }

function Update-List {
    $ui.Again.IsEnabled = $false
    $ui.List.Children.Clear()
    $ui.Status.Text = 'Checking, this takes a few seconds...'
    Wait-Screen
    try {
        $UsbSpeedRaw = $true
        $found = @(& $scan | Sort-Object @{ e = 'CanGoFaster'; Descending = $true }, Device)
        foreach ($item in $found) { Add-Row $item }
        $ui.Status.Text = if ($found) { 'Plugged in something new? Press Check again.' } else { 'No USB devices could be read.' }
    }
    catch {
        $folder = Join-Path $env:LOCALAPPDATA 'UsbSpeedCheck'
        New-Item -ItemType Directory -Force $folder | Out-Null
        Add-Content (Join-Path $folder 'error.log') "$(Get-Date) $($_ | Out-String)"
        $ui.Status.Text = "That did not work: $($_.Exception.Message)"
    }
    $ui.Again.IsEnabled = $true
}

$ui.Again.Add_Click({ Update-List })
$ui.Close.Add_Click({ $window.Close() })
$ui.Top.Add_MouseLeftButtonDown({ $window.DragMove() })
$window.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Escape') { $window.Close() } })

if ($TestShot) {
    $window.Show()
    Update-List
    $window.UpdateLayout(); Wait-Screen
    $shot = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$window.ActualWidth), ([int]$window.ActualHeight), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
    $shot.Render($window)
    $png = New-Object Windows.Media.Imaging.PngBitmapEncoder
    $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($shot))
    $stream = [IO.File]::Create($TestShot); $png.Save($stream); $stream.Close()
    $window.Close()
    return
}

$window.Add_ContentRendered({ Update-List })
[void]$window.ShowDialog()
