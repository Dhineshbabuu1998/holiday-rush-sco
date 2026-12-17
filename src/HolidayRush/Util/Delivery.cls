Class HolidayRush.Util.Delivery
{

/// Only arrivals before this date count (snapshot is Dec 11, 2026)
Parameter CUTOFF = "2026-12-12";

/// 1 = on time, 0 = late, "" = not delivered yet or no PO link (excluded)
ClassMethod OnTime(shipUid As %String, ata As %String) As %Integer [ SqlProc ]
{
    if (shipUid = "") || (ata = "") quit ""
    if '(..#CUTOFF ] $piece(ata, " ", 1)) quit ""
    set promised = ""
    &sql(SELECT TOP 1 po.requestedDeliveryDate INTO :promised
         FROM SC_Data.SupplyShipmentLine sl
         JOIN SC_Data.PurchaseOrder po ON po.uid = sl.purchaseOrderId
         WHERE sl.supplyShipmentId = :shipUid)
    if (SQLCODE '= 0) || (promised = "") quit ""
    quit ($piece(ata, " ", 1) '] $piece(promised, " ", 1))
}

/// 1 when the delivery counts toward the KPI
ClassMethod Counted(shipUid As %String, ata As %String) As %Integer [ SqlProc ]
{
    quit (..OnTime(shipUid, ata) '= "")
}

/// Text outcome for each shipment, used as a cube dimension
ClassMethod Outcome(shipUid As %String, ata As %String) As %String [ SqlProc ]
{
    set v = ..OnTime(shipUid, ata)
    quit $select(v = "": "NotCounted", v = 1: "OnTime", 1: "Late")
}

}