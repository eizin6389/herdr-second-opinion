function Get-Average {
    param([Parameter(Mandatory)][ValidateNotNullOrEmpty()][int[]]$Numbers)

    $sum = ($Numbers | Measure-Object -Sum).Sum
    return $sum / $Numbers.Count
}
