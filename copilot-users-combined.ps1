set PAYO_TOKEN=<your_pat>
set PAYO_ENT=payo
curl -H "Authorization: Bearer %PAYO_TOKEN%" -H "X-GitHub-Api-Version: 2022-11-28" https://api.github.com/enterprises/%PAYO_ENT%/copilot/metrics/reports/users-28-day/latest

# Take the outputted URL and Download it under the name payo.json. Unfortunately I can't test this in my env since I don't have a demo instance of github copilot for non-ghe.

$allRecords = Get-Content 'payo.json' | ConvertFrom-Json

$uniqueUsers = $allRecords | 
  Group-Object -Property user_login | 
  ForEach-Object {
    $userLogin = $_.Name
    $latestSampledAt = $_.Group | 
      ForEach-Object { 
        $_.totals_by_ide | 
        ForEach-Object { 
          if ($_.last_known_plugin_version.sampled_at) {
            [DateTime]$_.last_known_plugin_version.sampled_at
          }
        }
      } | 
      Where-Object { $_ } | 
      Sort-Object -Descending | 
      Select-Object -First 1
    
    [PSCustomObject]@{
      user_login = $userLogin
      latest_sampled_at = if ($latestSampledAt) { $latestSampledAt.ToString("o") } else { $null }
    }
  }

$uniqueUsers | Export-Csv 'users-uniq-payo.csv' -NoTypeInformation

set PAYOGIT_TOKEN=<your_pat>
set PAYOGIT_ENT=payogit
curl -H "Authorization: Bearer %PAYOGIT_TOKEN%" -H "X-GitHub-Api-Version: 2022-11-28" https://api.github.com/enterprises/%PAYOGIT_ENT%/copilot/metrics/reports/users-28-day/latest

# Take the outputted URL and Download it under the name payogit.json. Unfortunately I can't test this in my env since I don't have a demo instance of github copilot for non-ghe.


$allRecords = Get-Content 'payogit.json' | ConvertFrom-Json

$uniqueUsers = $allRecords | 
  Group-Object -Property user_login | 
  ForEach-Object {
    $userLogin = $_.Name
    $latestSampledAt = $_.Group | 
      ForEach-Object { 
        $_.totals_by_ide | 
        ForEach-Object { 
          if ($_.last_known_plugin_version.sampled_at) {
            [DateTime]$_.last_known_plugin_version.sampled_at
          }
        }
      } | 
      Where-Object { $_ } | 
      Sort-Object -Descending | 
      Select-Object -First 1
    
    [PSCustomObject]@{
      user_login = $userLogin
      latest_sampled_at = if ($latestSampledAt) { $latestSampledAt.ToString("o") } else { $null }
    }
  }

$uniqueUsers | Export-Csv 'users-uniq-payogit.csv' -NoTypeInformation

# Combine both CSV files and keep only the latest entry for each user
$payoCsv = Import-Csv 'users-uniq-payo.csv'
$payogitCsv = Import-Csv 'users-uniq-payogit.csv'

$combined = $payoCsv + $payogitCsv

$finalResult = $combined | 
  Group-Object -Property user_login | 
  ForEach-Object {
    $_.Group | 
    Where-Object { $_.latest_sampled_at } |
    Sort-Object { [DateTime]$_.latest_sampled_at } -Descending | 
    Select-Object -First 1
  }

$finalResult | Export-Csv 'users-combined-latest.csv' -NoTypeInformation


