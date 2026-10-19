# Windows PowerShell 5.1+ file picker for Godot executable. Outputs ONLY the chosen path.
Add-Type -AssemblyName System.Windows.Forms
$dialog = New-Object System.Windows.Forms.OpenFileDialog
$dialog.Title = "TANRILARIN CAGI - Godot 4 EXE dosyasini sec"
$dialog.Filter = "Godot / EXE (*.exe)|*.exe"
$dialog.CheckFileExists = $true
$dialog.Multiselect = $false
if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
    [Console]::Out.WriteLine($dialog.FileName)
}
