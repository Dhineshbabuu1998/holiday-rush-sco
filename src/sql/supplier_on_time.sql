-- Task 1: Supplier on-time delivery
--
-- Promised date : PurchaseOrder.requestedDeliveryDate
--                 (committedDeliveryDate is empty on all 1,510 POs)
-- Actual date   : SupplyShipment.actualTimeOfArrival
-- Scope         : shipments that arrived before 2026-12-12 (snapshot date: 2026-12-11)
-- On time       : arrival DATE <= promised DATE (same-day arrival counts as on time)
-- Link          : SupplyShipment.uid -> SupplyShipmentLine.supplyShipmentId
--                 SupplyShipmentLine.purchaseOrderId -> PurchaseOrder.uid
-- DISTINCT      : a shipment/PO pair is counted once, however many lines it has

SELECT
    x.supplierId,
    COUNT(*) AS deliveries,
    SUM(CASE WHEN CAST(x.ata AS DATE) <= CAST(x.promised AS DATE) THEN 1 ELSE 0 END) AS onTime,
    ROUND(100.0 * SUM(CASE WHEN CAST(x.ata AS DATE) <= CAST(x.promised AS DATE) THEN 1 ELSE 0 END) / COUNT(*), 1) AS onTimePct
FROM (
    SELECT DISTINCT
        sh.uid AS shipUid,
        sh.supplierId AS supplierId,
        sh.actualTimeOfArrival AS ata,
        po.uid AS poUid,
        po.requestedDeliveryDate AS promised
    FROM SC_Data.SupplyShipment sh
    JOIN SC_Data.SupplyShipmentLine sl ON sl.supplyShipmentId = sh.uid
    JOIN SC_Data.PurchaseOrder po ON po.uid = sl.purchaseOrderId
    WHERE sh.actualTimeOfArrival IS NOT NULL
      AND sh.actualTimeOfArrival < '2026-12-12'
) x
GROUP BY x.supplierId
ORDER BY onTimePct


-- Expected result on the contest dataset (snapshot 2026-12-11):
-- SUP-0005  267 deliveries  59.6%
-- SUP-0002  292             63.7%
-- SUP-0003  276             89.5%
-- SUP-0004  259             92.7%
-- SUP-0001  304             94.4%
-- SUP-0006  269             97.4%