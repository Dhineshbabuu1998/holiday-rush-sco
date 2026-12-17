Class HolidayRush.API.Lot Extends %CSP.REST
{

Parameter CONTENTTYPE = "application/json";

/// "Today" for the contest is Dec 11, 2026. Lots expiring before today + 21 days are skipped.
Parameter ASOF = "2026-12-11";

Parameter MINDAYS = 21;

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/lots/next" Method="GET" Call="NextLot"/>
</Routes>
}

ClassMethod NextLot() As %Status
{
    set item = %request.Get("item")
    if item = "" {
        set %response.Status = "400 Bad Request"
        write {"error":"item query parameter is required"}.%ToJSON()
        quit $$$OK
    }
    set asOf = %request.Get("asOf", ..#ASOF)
    set cutoff = $zdate($zdateh(asOf, 3) + ..#MINDAYS, 3) _ " 00:00:00"

    set sql = "SELECT TOP 1 ID, uid, lotNumber, productId, expirationDate, quantity, quantityReserved, siteLocationId "
            _ "FROM SC_Data.ProductInventory "
            _ "WHERE productId = ? AND quantity - COALESCE(quantityReserved,0) > 0 "
            _ "AND expirationDate IS NOT NULL AND expirationDate >= ? "
            _ "ORDER BY expirationDate ASC, ID ASC"
    set stmt = ##class(%SQL.Statement).%New()
    set sc = stmt.%Prepare(sql)
    quit:$$$ISERR(sc) sc
    set rs = stmt.%Execute(item, cutoff)

    if 'rs.%Next() {
        set %response.Status = "404 Not Found"
        write {"item":(item),"asOf":(asOf),"error":"no eligible lot found"}.%ToJSON()
        quit $$$OK
    }
    set lot = rs.%Get("lotNumber")
    if lot = "" set lot = rs.%Get("uid")
    set out = {
        "item": (item),
        "asOf": (asOf),
        "expiryCutoff": (cutoff),
        "lot": {
            "lotNumber": (lot),
            "expirationDate": (rs.%Get("expirationDate")),
            "quantity": (rs.%Get("quantity")),
            "quantityReserved": (rs.%Get("quantityReserved")),
            "siteLocationId": (rs.%Get("siteLocationId"))
        }
    }
    write out.%ToJSON()
    quit $$$OK
}

}