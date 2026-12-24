$OracleHost = "159.13.43.17"
$restoreuser = "restorecheck"
$restorekey = "$env:USERPROFILE\.ssh\oracle_restore_check"
$folder = "/backups/pi/uptime-kuma/"
$agekey = "C:\Users\User\restore-check\key.txt"
$temp = "C:\Users\User\restore-temp"

$newest = ssh -i $restorekey $restoreuser@$OracleHost "ls -1 $folder" | Select-Object -Last 1
Write-Host "Newest backup: $newest"

$fullpath = "$folder$newest"
scp -i $restorekey $restoreuser@${OracleHost}:$fullpath $temp

$decrypted = Join-Path $temp ($newest -replace '\.age$', '')
age --decrypt -i $agekey -o $decrypted "$temp\$newest"

tar -xf $decrypted -C $temp kuma.db
$dbpath = "$temp\kuma.db"
$integrity = python -c "import sqlite3; print(sqlite3.connect(r'$dbpath').execute('PRAGMA integrity_check').fetchone()[0])"
Remove-Item -Path "$temp\*" -Force
if ($integrity -eq "ok")
{
    Write-Host "PASS"; exit 0
} else {
    Write-Host "FAIL"; exit 1
}