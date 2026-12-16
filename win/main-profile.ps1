Set-PSReadLineOption -PredictionSource History
Set-PSReadLineOption -PredictionViewStyle ListView
Set-PSReadLineOption -EditMode Windows

function kill-msbuild {
	Get-Process | Where-Object { $_.Name -like '*MSBuild*' } | Stop-Process -Force
}

function kill-all {
	param(
		#Name of the process to find and kill
		[Parameter(Mandatory = $true)]
		[string]
		$ProcessName
	)
	Get-Process | Where-Object { $_.Name -eq $ProcessName} | Stop-Process -Force
}

function build-fast {
	[CmdletBinding()]
	param(
		# Name of one or multiple projects to process in the given workspaces.
		[Parameter(Mandatory = $false)]
		[string[]]
		$Projects
	)
	.\build.ps1 -NoRebuild -NoSetup $Projects
}

function build-only {
	[CmdletBinding()]
	param(
		# Name of one or multiple projects to process in the given workspaces.
		[Parameter(Mandatory = $false)]
		[string[]]
		$Projects
	)
	.\build.ps1 -NoSetup $Projects
}

function csproj-dep {
	[CmdletBinding()]
	param(
		# Name of one or multiple projects to process in the given workspaces.
		[Parameter(Mandatory = $false)]
		[string[]]
		$Projects
	)
	if(-not $Projects){
		Write-Host "Looking for csproj files recursively..."
		$Projects = $(get-childitem .\ -Recurse -File -Include "*.csproj").FullName
	}
	foreach ($Project in $Projects){
		if ( Test-Path ($Project)){
			Write-Host "Generating dependency graph for $Project"
			. DependencyVisualizer.exe $Project
			if ( $LastExitCode -ne 0) {
				add-content -Path "dep-failed-projects.txt" -value $Project -Encoding ASCII
			}
		} else {
			Write-Host "File not found: $Project"
		}
	}
}

function Invoke-DetectBlobEvent {
    [CmdletBinding()]
    param(
        [Parameter(
            Mandatory = $true,
            Position = 0,
            HelpMessage = "Path in the file repository (e.g. 'PaymentServerLog/SaCarteServer/R2023/Queued/psflf_20251126.csv')"
        )]
        [string]$FilePath
    )

    $payload = @(
        @{
            id              = "test-event-1"
            eventType       = "Microsoft.Storage.BlobCreated"
            subject         = "/blobServices/default/containers/filerepository/blobs/$FilePath"
            eventTime       = "2024-01-15T10:00:00Z"
            data            = @{
                url           = "http://127.0.0.1:10000/devstoreaccount1/filerepository/$FilePath"
                contentLength = 56000
                contentType   = "text/csv"
            }
            dataVersion     = "1.0"
            metadataVersion = "1"
        }
    )

    $jsonBody = ConvertTo-Json -InputObject $payload -Depth 3

    Invoke-RestMethod -Uri "http://localhost:7071/runtime/webhooks/EventGrid?functionName=DetectBlob" `
        -Method Post `
        -Headers @{ "aeg-event-type" = "Notification" } `
        -ContentType "application/json" `
        -Body $jsonBody
}

oh-my-posh init pwsh | Invoke-Expression