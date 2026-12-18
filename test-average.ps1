function Get-Average {
    param([int[]]$Numbers)

    $sum = ($Numbers | Measure-Object -Sum).Sum
    return $sum / $Numbers.Count
}
