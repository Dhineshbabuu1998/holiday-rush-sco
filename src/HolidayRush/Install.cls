Class HolidayRush.Install
{

ClassMethod Run() As %Status
{
    set base = "/tmp/hr/src/"

    write "== 1/5 Contest dataset",!
    do ##class(SC.Core.Util.DataLoader).LoadData("/tmp/dataset/")

    write "== 2/5 Classes and humidity object",!
    set list = $listbuild("HolidayRush/Util/Delivery.cls","HolidayRush/Util/SalesOrder.cls","HolidayRush/Util/Inventory.cls","HolidayRush/Util/Humidity.cls","HolidayRush/API/Lot.cls","model/HumidityReading.xml")
    for i = 1:1:$listlength(list) {
        set f = $listget(list, i)
        write f, ": "
        do $system.OBJ.Load(base_f, "ck")
    }

    write "== 3/5 Humidity readings",!
    do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM SC_Data.HumidityReading")
    set rs = ##class(%SQL.Statement).%ExecDirect(, "LOAD DATA FROM FILE '/tmp/humidity.csv' INTO SC_Data.HumidityReading (uid, locationId, observedAt, relativeHumidity, source) VALUES (uid, locationId, observedAt, relativeHumidity, source) USING {""from"":{""file"":{""header"":true}}}")
    write "SQLCODE ", rs.%SQLCODE, " rows ", rs.%ROWCOUNT, !

    write "== 4/5 Cubes",!
    set cubes = $listbuild("SupplierDeliveryCube","LateOrderCube","ExpiringInventoryCube","HumidityCube")
    for i = 1:1:$listlength(cubes) {
        set c = $listget(cubes, i)
        do $system.OBJ.Load(base_"cubes/"_c_".xml", "ck")
        set sc = ##class(%DeepSee.Utils).%BuildCube(c, 0, 0)
        write c, ": ", $select($$$ISOK(sc): "built", 1: "BUILD FAILED"), !
    }

    write "== 5/5 REST application",!
    new $namespace
    set $namespace = "%SYS"
    kill p
    set p("NameSpace") = "SC", p("DispatchClass") = "HolidayRush.API.Lot", p("Enabled") = 1, p("AutheEnabled") = 32
    if '##class(Security.Applications).Exists("/api/SC/holidayrush/v1") {
        set sc = ##class(Security.Applications).Create("/api/SC/holidayrush/v1", .p)
        write $select($$$ISOK(sc): "created", 1: "FAILED"), !
    } else {
        write "already exists", !
    }
    quit $$$OK
}

}