[CmdletBinding()]
param(
    [string]$Profile = 'general',
    [ValidateSet('Codex', 'Clipboard', 'Url')][string]$Mode = 'Codex'
)

$ErrorActionPreference = 'Stop'
if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') {
    throw 'Run this launcher with powershell.exe -STA or pwsh.exe -STA.'
}

Add-Type -AssemblyName PresentationFramework
$title = 'ChatGPT Prompt Launcher'

try {
    Import-Module (Join-Path $PSScriptRoot 'PromptLauncher.psm1')
    $templates = Join-Path $PSScriptRoot 'templates'
    $profiles = @(Get-PromptProfile -Directory $templates)
    if ($Profile -notin $profiles) {
        throw "Prompt profile '$Profile' was not found."
    }

    [xml]$layout = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        Title="ChatGPT Prompt Launcher" Width="660" Height="410" MinWidth="430" MinHeight="270"
        WindowStartupLocation="CenterScreen">
    <Grid Margin="16">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto" />
            <RowDefinition Height="*" />
            <RowDefinition Height="Auto" />
        </Grid.RowDefinitions>
        <StackPanel Orientation="Horizontal" Margin="0,0,0,12">
            <Label Content="_Profile" Target="{Binding ElementName=Profiles}" />
            <ComboBox Name="Profiles" MinWidth="150" TabIndex="0" AutomationProperties.Name="Prompt profile" />
            <CheckBox Name="UseBrowser" Content="Use _browser" Margin="16,0,0,0" TabIndex="2" VerticalAlignment="Center" />
        </StackPanel>
        <TextBox Grid.Row="1" Name="Prompt" AcceptsReturn="True" TextWrapping="Wrap"
                 VerticalScrollBarVisibility="Auto" Padding="8" FontSize="14" TabIndex="1"
                 AutomationProperties.Name="Prompt" />
        <DockPanel Grid.Row="2" Margin="0,12,0,0" LastChildFill="True">
            <Button Name="OpenChat" DockPanel.Dock="Right" Content="Run Codex" Padding="12,5" TabIndex="3" />
            <TextBlock Name="HelpText" Text="Ctrl+Enter sends to Codex. Esc cancels."
                       VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,8,0" />
        </DockPanel>
    </Grid>
</Window>
'@
    $reader = New-Object System.Xml.XmlNodeReader $layout
    try { $window = [Windows.Markup.XamlReader]::Load($reader) }
    finally { $reader.Close() }

    $profilePicker = $window.FindName('Profiles')
    foreach ($name in $profiles) {
        $item = New-Object Windows.Controls.ComboBoxItem
        $item.Content = $name.Substring(0, 1).ToUpperInvariant() + $name.Substring(1)
        $item.Tag = $name
        $null = $profilePicker.Items.Add($item)
        if ($name -eq $Profile) { $profilePicker.SelectedItem = $item }
    }
    $useBrowser = $window.FindName('UseBrowser')
    $inputBox = $window.FindName('Prompt')
    $openButton = $window.FindName('OpenChat')
    $helpText = $window.FindName('HelpText')
    $browserHelp = 'Ctrl+Enter to copy and open. Check for Temporary Chat before pasting.'
    if ($Mode -eq 'Url') {
        $useBrowser.Visibility = 'Collapsed'
        $openButton.Content = 'Open draft URL'
        $helpText.Text = 'Ctrl+Enter puts the prompt in the browser URL. Esc cancels.'
    }
    elseif ($Mode -eq 'Clipboard') {
        $openButton.Content = 'Copy and open'
        $helpText.Text = $browserHelp
    }
    else {
        $codexButtonText = $openButton.Content
        $codexHelp = $helpText.Text
        $updateBrowserChoice = {
            if ($useBrowser.IsChecked) {
                $openButton.Content = 'Copy and open'
                $helpText.Text = $browserHelp
            }
            else {
                $openButton.Content = $codexButtonText
                $helpText.Text = $codexHelp
            }
        }
        $useBrowser.Add_Checked($updateBrowserChoice)
        $useBrowser.Add_Unchecked($updateBrowserChoice)
    }

    $submit = {
        if ([string]::IsNullOrWhiteSpace($inputBox.Text)) {
            return
        }

        try {
            $instructions = Get-PromptTemplate -Directory $templates -Profile $profilePicker.SelectedItem.Tag
            $prompt = New-ChatGptPrompt -Instructions $instructions -InputText $inputBox.Text
            if ($Mode -eq 'Url') {
                Start-Process -FilePath (Get-ChatGptTemporaryUrl -Prompt $prompt) -ErrorAction Stop
            }
            elseif ($Mode -eq 'Codex' -and -not $useBrowser.IsChecked) {
                Start-CodexPrompt -Prompt $prompt
            }
            else {
                [Windows.Clipboard]::SetDataObject($prompt, $true)
                if ($useBrowser.IsChecked -or -not (Open-RunningChatGptApp)) {
                    Start-Process -FilePath (Get-ChatGptTemporaryUrl) -ErrorAction Stop
                }
            }
            $window.Close()
        }
        catch {
            $null = [Windows.MessageBox]::Show($window, $_.Exception.Message, $title, 'OK', 'Error')
        }
    }

    $openButton.IsEnabled = $false
    $inputBox.Add_TextChanged({ $openButton.IsEnabled = -not [string]::IsNullOrWhiteSpace($inputBox.Text) })
    $openButton.Add_Click({ & $submit })
    $window.Add_ContentRendered({ $null = $inputBox.Focus() })
    $window.Add_PreviewKeyDown({
        param($sender, $eventArgs)
        if ($eventArgs.Key -eq 'Escape') {
            $eventArgs.Handled = $true
            $window.Close()
        }
        elseif ($eventArgs.Key -eq 'Return' -and [Windows.Input.Keyboard]::Modifiers -eq 'Control') {
            $eventArgs.Handled = $true
            & $submit
        }
    })

    $null = $window.ShowDialog()
}
catch {
    $null = [Windows.MessageBox]::Show($_.Exception.Message, $title, 'OK', 'Error')
    exit 1
}
