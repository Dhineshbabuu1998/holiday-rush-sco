Class HolidayRush.Util.SalesOrder
{

/// Snapshot date: "today" for the contest
Parameter ASOF = "2026-12-11";

/// DeliveredLate, OpenPastDue, NotLate or NoPromise
ClassMethod LateStatus(orderUid As %String, committed As %String, status As %String) As %String [ SqlProc ]
{
    if (orderUid = "") || (committed = "") quit "NoPromise"
    set cdate = $piece(committed, " ", 1)
    set ata = ""
    &sql(SELECT MAX(sh.actualTimeOfArrival) INTO :ata
         FROM SC_Data.SalesShipmentLine sl
         JOIN SC_Data.SalesShipment sh ON sh.uid = sl.salesShipmentId
         WHERE sl.salesOrderId = :orderUid AND sh.actualTimeOfArrival IS NOT NULL)
    if (ata '= "") && ($piece(ata, " ", 1) ] cdate) quit "DeliveredLate"
    if (..#ASOF ] cdate) && ($zconvert(status, "U") '= "CLOSED") quit "OpenPastDue"
    quit "NotLate"
}

/// 1 = late (either kind), 0 = not late
ClassMethod IsLate(orderUid As %String, committed As %String, status As %String) As %Integer [ SqlProc ]
{
    set s = ..LateStatus(orderUid, committed, status)
    quit (s = "DeliveredLate") || (s = "OpenPastDue")
}

}