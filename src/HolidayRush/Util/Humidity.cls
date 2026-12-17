Class HolidayRush.Util.Humidity
{

/// Relative humidity (%) at or above which soft goods such as cookies risk going stale
Parameter THRESHOLD = 70;

/// High, Normal or NoData
ClassMethod Level(h As %Numeric) As %String [ SqlProc ]
{
    if h = "" quit "NoData"
    quit $select(h >= ..#THRESHOLD: "High", 1: "Normal")
}

/// 1 when humidity is at or above the threshold
ClassMethod IsHigh(h As %Numeric) As %Integer [ SqlProc ]
{
    if h = "" quit 0
    quit (h >= ..#THRESHOLD)
}

}