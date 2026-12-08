<# GET IP DATA FROM SHODAN
Author: Giuseppe Malandrone
Description: Takes as an input a Shodan API key and an IP address and returns some data about it
Input: $ApiKey, $IP
Output: $ShodanIPData
Use:
	$ShodanIPData = GetIPDataFromShodan $APIkey $IP
#>
function GetIPDataFromShodan {
	param( 
	[Parameter(Mandatory = $True)] [string] $APIkey,
 	[Parameter(Mandatory = $True)] [string] $IP
	)

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Uri =  "https://api.shodan.io/shodan/host/"+$IP+"?key="+$APIkey

$ShodanIPData =""
try {	
		$ShodanIPData = Invoke-RestMethod -Method Get -Uri $Uri
    } catch {
		Write-Host "Cannot get data. Please insert a valid API key" -Foregroundcolor red
	}

Sleep 5

return $ShodanIPData
}

<# SHODAN QUERY
Author: Giuseppe Malandrone
Description: Takes as an input a Shodan API key and a query returns related results found by the Shodan search engine
Input: $ApiKey, $Query
Output: $ShodanResults
Use:
	1	$ShodanResults = ShodanQuery $APIkey $Query
	2	$ShodanResults = ShodanQuery $APIkey $Query $Facets
#>
function ShodanQuery {
	param( 
	[Parameter(Mandatory = $True)] [string] $APIkey,
 	[Parameter(Mandatory = $True)] [string] $Query,
	[Parameter(Mandatory = $False)] [string] $Facets
	)

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

if($Facets) {
	$Uri =  'https://api.shodan.io/shodan/host/search?key='+$APIkey+'&query='+$Query+'&facets='+$Facets
} else {
	$Uri =  'https://api.shodan.io/shodan/host/search?key='+$APIkey+'&query='+$Query
}

$ShodanResults =""
try {	
		$ShodanResults = Invoke-RestMethod -Method Get -Uri $Uri
    } catch {
		Write-Host "Cannot get data. Please insert a valid API key" -Foregroundcolor red
	}

Sleep 5

return $ShodanResults
}

<# SHODAN MEMBER QUERY
Author: Giuseppe Malandrone
Description:  Retrieves Shodan search results using an API key and a query string, with a configurable maximum number of pages to retrieve. Only results with a detection timestamp later than the specified date are returned
Input: $ApiKey, $Query, $PageLimit, $DateFrom, $Facets
Output: $ShodanResults
Use:
	$Query = "port:443 200 OK" 
	$ShodanResults = ShodanMemberQuery $APIkey $Query 5 "01/12/2026"
	
#>
function ShodanMemberQuery {
    param(
        [Parameter(Mandatory=$true)]
        [string]$APIkey,

        [Parameter(Mandatory=$true)]
        [string]$Query,
		
		[Parameter(Mandatory=$true)]
        [int]$PageLimit,

        [Parameter(Mandatory=$true)]
        [string]$DateFrom,
		
		[Parameter(Mandatory=$false)]
        [string]$Facets
    )

    [Net.ServicePointManager]::SecurityProtocol =
        [Net.SecurityProtocolType]::Tls12

    try {
        $FilterDate = [datetime]::ParseExact(
            $DateFrom,
            "dd/MM/yyyy",
            [System.Globalization.CultureInfo]::InvariantCulture
        )
    }
    catch {
        Write-Host "Invalid date format. Use dd/MM/yyyy" -ForegroundColor Red
        return $null
    }

    $AllResults = [System.Collections.Generic.List[object]]::new()

    $Page = 1
    $Total = 0

    do {
        $Params = @{
            key   = $APIkey
            query = $Query
            page  = $Page
        }

        if ($Facets) {
            $Params.facets = $Facets
        }

        $EncodedParams = ($Params.GetEnumerator() | ForEach-Object {
            "$([uri]::EscapeDataString($_.Key))=$([uri]::EscapeDataString([string]$_.Value))"
        }) -join '&'

        $Uri = "https://api.shodan.io/shodan/host/search?$EncodedParams"

        try {
            Write-Host "Downloading page $Page..." -ForegroundColor Cyan

            $Response = Invoke-RestMethod `
                -Method Get `
                -Uri $Uri `
                -ErrorAction Stop

            $Total = $Response.total

            foreach ($Match in $Response.matches) {

                if ($Match.timestamp) {

                    $Timestamp = [datetime]::Parse(
                        $Match.timestamp,
                        [System.Globalization.CultureInfo]::InvariantCulture
                    )

                    if ($Timestamp -gt $FilterDate) {
                        $AllResults.Add($Match)
                    }
                }
            }

            Write-Host "Page $Page completed." -ForegroundColor Green
            Write-Host "Matching results: $($AllResults.Count)" -ForegroundColor Yellow
            Write-Host "Total available: $Total" -ForegroundColor Gray

            $Page++

            Start-Sleep -Seconds 5

        }
        catch {
            Write-Host "Error on page $Page : $_" -ForegroundColor Red
            break
        }

    } while ($Page -le $PageLimit -and $Response.matches.Count -gt 0)

    Write-Host "Completed: $($AllResults.Count) results newer than $DateFrom" `
        -ForegroundColor Green

return $AllResults.ToArray()
}
