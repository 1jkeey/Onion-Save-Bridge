Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Windows.Forms

$ScriptRoot = if ($MyInvocation.MyCommand.Path) {
    Split-Path -Parent $MyInvocation.MyCommand.Path
} else {
    [AppDomain]::CurrentDomain.BaseDirectory.TrimEnd('\')
}

$DbPath     = Join-Path $ScriptRoot "games_db.json"
$BackupsDir = Join-Path $ScriptRoot "SafetyBackups"

if (-not (Test-Path $BackupsDir)) {
    New-Item -ItemType Directory -Path $BackupsDir -Force | Out-Null
}

if (-not (Test-Path $DbPath)) {
    [System.Windows.MessageBox]::Show("Файл базы игр games_db.json не найден рядом с программой!", "Ошибка", "OK", "Error")
    exit
}

$script:GamesDb = Get-Content $DbPath -Raw -Encoding UTF8 | ConvertFrom-Json

function Resolve-PcSaveFolder {
    param([string]$TemplatePath)
    $expanded = [Environment]::ExpandEnvironmentVariables($TemplatePath)

    if ($expanded.EndsWith("\*")) {
        $parent = $expanded.Substring(0, $expanded.Length - 2)
        if (Test-Path $parent) {
            $subDirs = Get-ChildItem -Path $parent -Directory | Sort-Object LastWriteTime -Descending
            if ($subDirs.Count -gt 0) { return $subDirs[0].FullName }
            return $parent
        }
        return $parent
    }
    return $expanded
}

function Detect-GameFromPs5Folder {
    param([string]$FolderPath)
    if (-not (Test-Path $FolderPath)) { return $null }

    $searchText = $FolderPath
    $paramJson = Get-ChildItem -Path $FolderPath -Filter "param.json" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($paramJson) {
        $searchText += " " + (Get-Content $paramJson.FullName -Raw -ErrorAction SilentlyContinue)
    }

    if ($searchText -match '(PPSA\d{5})') {
        $titleId = $Matches[1]
        foreach ($g in $script:GamesDb) {
            if ($g.ps5_title_ids -contains $titleId) { return $g }
        }
    }
    return $null
}



[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Onion Save Bridge — Конвертер сейвов PS5 ↔ ПК" Height="630" Width="820"
        WindowStartupLocation="CenterScreen" ResizeMode="CanMinimize"
        Background="#0F1117" Foreground="#E6EDF3" FontFamily="Segoe UI">

    <Window.Resources>
        <Style TargetType="Button">
            <Setter Property="Background" Value="#21262D"/>
            <Setter Property="Foreground" Value="#E6EDF3"/>
            <Setter Property="BorderBrush" Value="#30363D"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="14,8"/>
            <Setter Property="FontSize" Value="13"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="8" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Background" Value="#30363D"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="PrimaryButton" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
            <Setter Property="Background" Value="#2563EB"/>
            <Setter Property="BorderBrush" Value="#3B82F6"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Style.Triggers>
                <Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="#1D4ED8"/></Trigger>
            </Style.Triggers>
        </Style>

        <Style x:Key="SuccessButton" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
            <Setter Property="Background" Value="#16A34A"/>
            <Setter Property="BorderBrush" Value="#22C55E"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Style.Triggers>
                <Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="#15803D"/></Trigger>
            </Style.Triggers>
        </Style>

        <Style TargetType="TextBox">
            <Setter Property="Background" Value="#0D1117"/>
            <Setter Property="Foreground" Value="#E6EDF3"/>
            <Setter Property="BorderBrush" Value="#30363D"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="8,6"/>
            <Setter Property="FontSize" Value="13"/>
            <Setter Property="VerticalContentAlignment" Value="Center"/>
        </Style>
    </Window.Resources>

    <Grid Margin="20">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
        </Grid.RowDefinitions>

    <Grid Grid.Row="0" Margin="0,0,0,14">
    <Grid.ColumnDefinitions>
        <ColumnDefinition Width="Auto"/>
        <ColumnDefinition Width="*"/>
        <ColumnDefinition Width="Auto"/>
    </Grid.ColumnDefinitions>
    <Image x:Name="ImgLogo" Grid.Column="0" Width="48" Height="48" Margin="0,0,12,0" VerticalAlignment="Center"/>
    <StackPanel Grid.Column="1" Margin="0,0,16,0" VerticalAlignment="Center">
        <TextBlock Text="Onion Save Bridge" FontSize="22" FontWeight="Bold" Foreground="#FFFFFF"/>
        <TextBlock Text="Перенос расшифрованных сохранений между PS5 (после дампа через GarlicTransfer / Apollo / FTP) и ПК (Steam / Epic)"
                   FontSize="12" Foreground="#8B949E" TextWrapping="Wrap" Margin="0,2,0,0"/>
    </StackPanel>
    <Button x:Name="BtnOpenBackups" Grid.Column="2" Content="Папка бэкапов" VerticalAlignment="Center"/>
</Grid>


        <Border Grid.Row="1" Background="#161B22" BorderBrush="#30363D" BorderThickness="1" CornerRadius="10" Padding="14" Margin="0,0,0,10">
            <StackPanel>
                <TextBlock Text="1. Игра (определяется автоматически по Title ID или выбирается из базы games_db.json)" FontSize="13" FontWeight="SemiBold" Foreground="#58A6FF" Margin="0,0,0,6"/>
                <ComboBox x:Name="CmbGames" Height="34" FontSize="13" VerticalContentAlignment="Center"/>
                <TextBlock x:Name="TxtGameNote" Text="" FontSize="11" Foreground="#D29922" TextWrapping="Wrap" Margin="0,6,0,0"/>
            </StackPanel>
        </Border>

        <Border Grid.Row="2" Background="#161B22" BorderBrush="#30363D" BorderThickness="1" CornerRadius="10" Padding="14" Margin="0,0,0,10">
            <StackPanel>
                <TextBlock Text="2. Папка расшифрованного сейва PS5 (из GarlicTransfer — можно перетащить мышкой)" FontSize="13" FontWeight="SemiBold" Foreground="#58A6FF" Margin="0,0,0,6"/>
                <Grid>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>
                    <TextBox x:Name="TxtPs5Dir" Grid.Column="0" Height="34" Margin="0,0,8,0" AllowDrop="True"/>
                    <Button x:Name="BtnBrowsePs5" Grid.Column="1" Content="Выбрать папку PS5..." Height="34"/>
                </Grid>
            </StackPanel>
        </Border>

        <Border Grid.Row="3" Background="#161B22" BorderBrush="#30363D" BorderThickness="1" CornerRadius="10" Padding="14" Margin="0,0,0,12">
            <StackPanel>
                <TextBlock Text="3. Папка сохранений игры на ПК (Steam / Epic — можно перетащить мышкой)" FontSize="13" FontWeight="SemiBold" Foreground="#58A6FF" Margin="0,0,0,6"/>
                <Grid Margin="0,0,0,12">
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>
                    <TextBox x:Name="TxtPcDir" Grid.Column="0" Height="34" Margin="0,0,8,0" AllowDrop="True"/>
                    <Button x:Name="BtnBrowsePc" Grid.Column="1" Content="Обзор..." Height="34" Margin="0,0,8,0"/>
                    <Button x:Name="BtnOpenPcDir" Grid.Column="2" Content="📂" ToolTip="Открыть папку ПК в Проводнике" Height="34" Padding="12,6"/>
                </Grid>

                <StackPanel Orientation="Horizontal">
                    <Button x:Name="BtnPs5ToPc" Content="Конвертировать: PS5 → ПК" Style="{StaticResource PrimaryButton}" Margin="0,0,12,0"/>
                    <Button x:Name="BtnPcToPs5" Content="Конвертировать: ПК → PS5" Style="{StaticResource SuccessButton}"/>
                </StackPanel>
            </StackPanel>
        </Border>

        <Border Grid.Row="4" Background="#0D1117" BorderBrush="#30363D" BorderThickness="1" CornerRadius="8" Padding="10">
            <TextBox x:Name="TxtLog" Background="Transparent" BorderThickness="0" Foreground="#7EE787"
                     FontFamily="Consolas" FontSize="12" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"/>
        </Border>
    </Grid>
</Window>
"@
$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

$CmbGames       = $window.FindName("CmbGames")
$TxtGameNote    = $window.FindName("TxtGameNote")
$TxtPs5Dir      = $window.FindName("TxtPs5Dir")
$BtnBrowsePs5   = $window.FindName("BtnBrowsePs5")
$TxtPcDir       = $window.FindName("TxtPcDir")
$BtnBrowsePc    = $window.FindName("BtnBrowsePc")
$BtnOpenPcDir   = $window.FindName("BtnOpenPcDir")
$BtnPs5ToPc     = $window.FindName("BtnPs5ToPc")
$BtnPcToPs5     = $window.FindName("BtnPcToPs5")
$BtnOpenBackups = $window.FindName("BtnOpenBackups")
$TxtLog         = $window.FindName("TxtLog")
$ImgLogo  = $window.FindName("ImgLogo")
$LogoPath = Join-Path $ScriptRoot "chipollino.png"
if (Test-Path $LogoPath) { $ImgLogo.Source = $LogoPath }


function Write-Log([string]$Msg) {
    $time = Get-Date -Format "HH:mm:ss"
    $TxtLog.AppendText("[$time] $Msg`r`n")
    $TxtLog.ScrollToEnd()
}

function Create-SafetyBackup([string]$SourceDir, [string]$Tag) {
    if (-not (Test-Path $SourceDir)) { return }
    $items = Get-ChildItem -Path $SourceDir
    if ($items.Count -eq 0) { return }

    $stamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
    $dest = Join-Path $BackupsDir "${Tag}_${stamp}"
    New-Item -ItemType Directory -Path $dest -Force | Out-Null
    Copy-Item -Path (Join-Path $SourceDir "*") -Destination $dest -Recurse -Force
    Write-Log "Создан страховочный бэкап: $dest"
}

function Set-Ps5Folder([string]$Path) {
    $TxtPs5Dir.Text = $Path
    $detected = Detect-GameFromPs5Folder -FolderPath $Path
    if ($detected) {
        for ($i = 0; $i -lt $script:GamesDb.Count; $i++) {
            if ($script:GamesDb[$i].id -eq $detected.id) {
                $CmbGames.SelectedIndex = $i
                Write-Log "Автоопределена игра: $($detected.name)"
                break
            }
        }
    } else {
        Write-Log "Указана папка PS5: $Path (Title ID не найден, проверьте выбор игры вручную)"
    }
}

foreach ($game in $script:GamesDb) {
    $CmbGames.Items.Add("$($game.name) [$($game.ps5_title_ids -join ', ')]") | Out-Null
}

$CmbGames.Add_SelectionChanged({
    if ($CmbGames.SelectedIndex -lt 0) { return }
    $game = $script:GamesDb[$CmbGames.SelectedIndex]
    $TxtGameNote.Text = "Примечание: $($game.notes)"
    $resolvedPc = Resolve-PcSaveFolder -TemplatePath $game.pc_save_path
    $TxtPcDir.Text = $resolvedPc

    if (Test-Path $resolvedPc) {
        Write-Log "Найдена папка ПК-сейвов для '$($game.name)': $resolvedPc"
    } else {
        Write-Log "Папка ПК-сейвов по умолчанию не найдена ($resolvedPc). Укажите её вручную при необходимости."
    }
})

$BtnBrowsePs5.Add_Click({
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = "Выберите папку с расшифрованным сейвом PS5 (из GarlicTransfer)"
    if ($dlg.ShowDialog() -eq "OK") { Set-Ps5Folder -Path $dlg.SelectedPath }
})

$TxtPs5Dir.Add_PreviewDragOver({
    param($s, $e)
    if ($e.Data.GetDataPresent([Windows.DataFormats]::FileDrop)) {
        $e.Effects = [Windows.DragDropEffects]::Copy
        $e.Handled = $true
    }
})
$TxtPs5Dir.Add_Drop({
    param($s, $e)
    $items = $e.Data.GetData([Windows.DataFormats]::FileDrop)
    if ($items -and (Test-Path $items[0] -PathType Container)) { Set-Ps5Folder -Path $items[0] }
})
$BtnBrowsePc.Add_Click({
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = "Выберите папку сохранений игры на ПК"
    if ($dlg.ShowDialog() -eq "OK") { $TxtPcDir.Text = $dlg.SelectedPath }
})

$TxtPcDir.Add_PreviewDragOver({
    param($s, $e)
    if ($e.Data.GetDataPresent([Windows.DataFormats]::FileDrop)) {
        $e.Effects = [Windows.DragDropEffects]::Copy
        $e.Handled = $true
    }
})
$TxtPcDir.Add_Drop({
    param($s, $e)
    $items = $e.Data.GetData([Windows.DataFormats]::FileDrop)
    if ($items -and (Test-Path $items[0] -PathType Container)) {
        $TxtPcDir.Text = $items[0]
        Write-Log "Указана папка ПК: $($items[0])"
    }
})

$BtnOpenPcDir.Add_Click({
    $dir = $TxtPcDir.Text.Trim()
    if ($dir -and (Test-Path $dir)) {
        Start-Process explorer.exe $dir
    } else {
        Write-Log "Папка ПК ещё не существует: $dir"
    }
})

$BtnPs5ToPc.Add_Click({
    $game = $script:GamesDb[$CmbGames.SelectedIndex]
    $ps5Dir = $TxtPs5Dir.Text.Trim()
    $pcDir  = $TxtPcDir.Text.Trim()

    if (-not (Test-Path $ps5Dir)) { Write-Log "Укажите существующую папку сейва PS5!"; return }
    if (-not $pcDir) { Write-Log "Укажите папку сохранений ПК!"; return }

    $savFiles = Get-ChildItem -Path $ps5Dir -Filter $game.save_extension -Recurse -File
    if ($savFiles.Count -eq 0) {
        Write-Log "В папке PS5 не найдены файлы по маске $($game.save_extension). Проверьте, расшифрован ли сейв!"
        return
    }

    if (-not (Test-Path $pcDir)) { New-Item -ItemType Directory -Path $pcDir -Force | Out-Null }
    Create-SafetyBackup -SourceDir $pcDir -Tag "PC_$($game.id)"

    foreach ($f in $savFiles) {
        Copy-Item -Path $f.FullName -Destination (Join-Path $pcDir $f.Name) -Force
        Write-Log "Перенесён файл: $($f.Name) -> $pcDir"
    }
    Write-Log "Готово! Конвертация PS5 → ПК завершена успешно."
})

$BtnPcToPs5.Add_Click({
    $game = $script:GamesDb[$CmbGames.SelectedIndex]
    $ps5Dir = $TxtPs5Dir.Text.Trim()
    $pcDir  = $TxtPcDir.Text.Trim()

    if (-not (Test-Path $pcDir)) { Write-Log "Папка сохранений ПК не найдена!"; return }
    if (-not (Test-Path $ps5Dir)) { Write-Log "Укажите базовую папку расшифрованного сейва PS5 (шаблон структуры для GarlicTransfer)!"; return }

    $savFiles = Get-ChildItem -Path $pcDir -Filter $game.save_extension -File
    if ($savFiles.Count -eq 0) {
        Write-Log "В папке ПК не найдены файлы по маске $($game.save_extension)."
        return
    }

    Create-SafetyBackup -SourceDir $ps5Dir -Tag "PS5_$($game.id)"

    $existingPs5Sav = Get-ChildItem -Path $ps5Dir -Filter $game.save_extension -Recurse -File | Select-Object -First 1
    $targetPs5Dir = if ($existingPs5Sav) { $existingPs5Sav.DirectoryName } else { $ps5Dir }

    foreach ($f in $savFiles) {
        Copy-Item -Path $f.FullName -Destination (Join-Path $targetPs5Dir $f.Name) -Force
        Write-Log "Перенесён файл: $($f.Name) -> $targetPs5Dir"
    }
    Write-Log "Готово! Теперь зашифруйте и переподпишите эту папку в GarlicTransfer для загрузки на PS5."
})

$BtnOpenBackups.Add_Click({ Start-Process explorer.exe $BackupsDir })

Write-Log "Onion Save Bridge готов к работе. Загружено игр в базе: $($script:GamesDb.Count)."
$CmbGames.SelectedIndex = 0

$window.ShowDialog() | Out-Null
