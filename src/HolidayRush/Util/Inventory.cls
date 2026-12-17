Class HolidayRush.Util.Inventory
{

/// "Today" for the contest
Parameter ASOF = "2026-12-11";

/// First safe day: Dec 11 + 21 days
Parameter CUTOFF = "2027-01-01";

/// Expired, Expiring (within 21 days), OK or NoDate
ClassMethod ExpiryStatus(exp As %String) As %String [ SqlProc ]
{
    if exp = "" quit "NoDate"
    set d = $piece(exp, " ", 1)
    if ..#ASOF ] d quit "Expired"
    if ..#CUTOFF ] d quit "Expiring"
    quit "OK"
}

/// 1 when the row has an expiry date (used as the denominator flag)
ClassMethod Considered(exp As %String) As %Integer [ SqlProc ]
{
    quit (exp '= "")
}

}