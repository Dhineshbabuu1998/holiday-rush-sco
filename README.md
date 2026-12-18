# Holiday Rush for CrunchCo

**TL;DR:** A one-command add-on for the InterSystems Supply Chain Orchestrator (SCO) Community Edition that gives CrunchCo's warehouse manager Sam four things for the holiday rush: a **supplier on-time delivery KPI**, a **next-expiring-lot REST API**, **humidity alerts that raise SCO issues**, and a **warehouse dashboard** with the KPIs Sam cares about. Everything is built on SCO features (Analytics Cubes, Business KPIs, Issue Management, Data Model, IRIS REST). Install: run the contest's `./setup.sh`, then `./scripts/install.sh` from this repo. About 10 minutes.

Built for the InterSystems Programming Contest: Holiday Rush Supply Chain.

## What Sam gets

| Sam's problem | What this adds | Result on the Dec 11, 2026 snapshot |
|---|---|---|
| Late suppliers | **Supplier On-Time Delivery %** KPI, broken down by supplier, with yellow below 90% and red below 80% | 83% overall (1381 of 1667 deliveries). SUP-0005 (59.6%) and SUP-0002 (63.7%) are the problem suppliers |
| Expiring stock | **Next-expiring-lot API**, plus **% inventory expiring within 21 days** and **% already expired** KPIs | 49.8% of stock quantity expires within 21 days, 4.1% has already expired |
| Humidity | **Humidity KPI** that raises an SCO **issue** for every hourly reading at or above 70% | 35 issues for the Dec 8-10 storm |
| One screen | **Dashboard** with five KPI tiles (each split by a breakdown) and a stock table | See below |
| Late orders | **Late Sales Orders** KPI | 1,035 orders (946 delivered after the committed date, 89 open past due) |
| Revenue | **Revenue by Product** KPI | 361,968.39 |

![Dashboard](docs/dashboard.png)

## Requirements

* Docker and Git
* Bash: Linux, macOS, WSL, or **Git Bash on Windows**
* The contest repo [sc-developer-contest-setup](https://github.com/isc-chlangle/sc-developer-contest-setup), which starts SCO Community Edition (`intersystems/supplychainorchestrator-community:2026.1-1.7.3`) and the SCO Workbench

## Install

1. Start SCO and the Workbench with the contest's own setup (see its README):

   ```bash
   git clone https://github.com/isc-chlangle/sc-developer-contest-setup.git
   cd sc-developer-contest-setup
   ./setup.sh
   ```

   Wait until `docker ps` shows the SCO container (`sco-ce-setup-sco-1`) as `(healthy)`. Don't open the Workbench yet (see the note in step 2).

2. Install this project on top of it:

   ```bash
   git clone https://github.com/Dhineshbabuu1998/holiday-rush-sco.git
   cd holiday-rush-sco
   ./scripts/install.sh
   ```

   A fresh Community Edition starts with expired passwords, so if you open the Workbench (http://localhost:3000) before this step it shows **"SCO rejected the credentials"**. That is expected. `install.sh` clears the expiry as its first action, after which you click **Retry** in the Workbench. No restart is needed.

3. Check the output. At the end the script prints the live KPI values. You should see:

   | Check | Expected |
   |---|---|
   | `SupplierOnTimeDelivery` | 83 |
   | `LateSalesOrders` | 1035 |
   | `RevenueByProduct` | 361968.39 |
   | `HighHumidityReadings` | 35 |
   | Next lot for PART004 | expires 2027-01-01 11:05, quantity 70 |

4. Open the Workbench at http://localhost:3000 and add the dashboard tiles (below).

The script is meant for a fresh SCO. The dataset step skips itself if data is already loaded, but running the script again will post the KPIs a second time.

Defaults you can override with environment variables: `SCO_CONTAINER` (`sco-ce-setup-sco-1`), `SCO_URL` (`http://localhost:52773`), `SCO_USER` (`superuser`), `SCO_PASSWORD` (`SYS`).

### What `install.sh` does

1. Clones the contest dataset at a pinned commit (`90f15b90705043aab2cd79092db925acc3604a62`) and loads it with SCO's own `SC.Core.Util.DataLoader`.
2. Imports the helper classes in `src/HolidayRush`, the REST class, and the custom `HumidityReading` object.
3. Loads the humidity readings from `data/humidity_LOC-WARE-001.csv`.
4. Imports and builds four analytics cubes from `src/cubes`.
5. Creates the REST application `/api/SC/holidayrush/v1`.
6. Creates six Business KPIs from `src/kpis/*.json` through the SCO KPI API.

### Dashboard tiles

The Workbench keeps the dashboard in its own storage, not in SCO, and the installer does not create it. Open **Dashboard** in the Workbench (http://localhost:3000); it can take a second or two to load. If it is empty, click **+ Add tile**, choose **KPI**, pick the KPI, set **Break down by** to the dimension below (the only option besides "single value"), and click **Save**:

| KPI to select | Break down by | Tile it creates |
|---|---|---|
| Supplier On-Time Delivery % | Supplier ID | Supplier On Time Delivery by Supplier ID |
| Late Sales Orders | Late Status | Late Sales Orders by Late Status |
| % Inventory Expiring Within 21 Days | Product | Expiring Inventory Pct by Product |
| % Inventory Already Expired | Product | Expired Inventory Pct by Product |
| Revenue by Product | Product Name | Revenue By Product by Product Name |

Then add a sixth tile: **+ Add tile**, choose **Table**, and select **Product Inventory**. It lists the stock lots with their expiry dates, so Sam can see the oldest stock next to the expiry KPIs.

**Why the installer does not create the dashboard:** the Workbench stores the dashboard, together with its other settings, in a single SQLite database file (`workbench.sqlite`) inside a Docker volume, and that file is written to continuously. Copying a live database file from one machine into another can corrupt it and stop the Workbench from starting, so the installer leaves it alone. [docs/dashboard.png](docs/dashboard.png) shows the finished result.

## How each task works

### 1. Supplier performance KPI

* **Cube:** `SupplierDeliveryCube` on `SC.Data.SupplyShipment`, with dimensions `supplier`, `outcome` (OnTime, Late, NotCounted) and `counted`.
* **KPI:** `SupplierOnTimeDelivery`, a percentage of OnTime over counted deliveries, by supplier. Thresholds: yellow below 90, red below 80.
* **Rule:** a delivery is on time if the shipment's actual arrival **date** is on or before the purchase order's **requested** delivery date. The dataset's `committedDeliveryDate` is empty on all 1,510 purchase orders, so `requestedDeliveryDate` is used. Shipments are linked to purchase orders through `SupplyShipmentLine`. Only shipments that arrived before Dec 12, 2026 are counted, and 110 undelivered shipments are left out.
* The helper is `src/HolidayRush/Util/Delivery.cls`, and the plain SQL version of the same rule is `src/sql/supplier_on_time.sql`.

| Supplier | On-time % |
|---|---|
| SUP-0006 | 97.4 |
| SUP-0001 | 94.4 |
| SUP-0004 | 92.7 |
| SUP-0003 | 89.5 |
| SUP-0002 | 63.7 |
| SUP-0005 | 59.6 |

The KPI panel rounds to whole numbers, so 97.4 shows as 98.

![Supplier KPI](docs/kpi-supplier.png)

### 2. Next-expiring-lot API

```
GET /api/SC/holidayrush/v1/lots/next?item=PART004
```

Authenticate with your SCO user (`superuser` / `SYS` by default). It returns the in-stock lot that expires next.

* **Skipped:** lots that are already expired, lots expiring within 21 days of "today" (Dec 11, 2026, so before Jan 1, 2027), and lots with nothing available.
* **In stock** means `quantity - quantityReserved > 0`.
* A lot expiring exactly at the cutoff date is kept.
* The dataset has no lot numbers, so the lot's unique ID is returned in `lotNumber`.
* An optional `asOf=YYYY-MM-DD` parameter changes the reference date. A missing `item` returns 400, and no eligible lot returns 404.

```json
{"item":"PART004","asOf":"2026-12-11","expiryCutoff":"2027-01-01 00:00:00","lot":{"lotNumber":"d205327a-20e4-4eb7-a7a7-1fb601614e7a","expirationDate":"2027-01-01 11:05:00","quantity":70,"quantityReserved":"","siteLocationId":"LOC-WARE-001"}}
```

Code: `src/HolidayRush/API/Lot.cls`.

![Lot API](docs/lot-api.png)

### 3. Humidity alerts

* **Weather source:** a deterministic, mock hourly feed for the warehouse, `LOC-WARE-001` (the CrunchCo Distribution Center in Harrisburg, PA), from Dec 1 to Dec 11, 2026, with a damp winter storm on Dec 8-10. It is generated by `scripts/make_humidity_csv.py` and committed as `data/humidity_LOC-WARE-001.csv` (264 readings), so the install needs no internet or weather account.
* **Data model:** a custom SCO object, `HumidityReading` (`src/model`), created in the Workbench's Data Model.
* **Data Integration:** during development an integration called "Warehouse Humidity" (Local File, target `HumidityReading`, five field mappings) was configured in the Workbench's Data Integration page (see the screenshot below). The Workbench stores it in its own storage, so the installer does not recreate it. Its **Deploy** button also needs AWS Bedrock credentials that the Community image does not include, so `install.sh` loads the same file with the SQL `LOAD DATA` command instead. To recreate the mapping by hand: Data Integration, **+**, source **Local File**, upload `data/humidity_LOC-WARE-001.csv`, target `HumidityReading`, **Auto-map**, **Save**.
* **Alerting:** cube `HumidityCube` and KPI `HighHumidityReadings` count hourly readings at or above **70% relative humidity** (the point where soft goods such as cookies start to take on moisture; this threshold is an assumption). The KPI has **Raise Issues** on, so each high reading becomes an open issue in **Issue Management**. Thresholds: watching at 1, warning at 10.
* **Result:** 35 high readings, so 35 issues. Each issue names the reading, for example `HumidityReading LOC-WARE-001-2026-12-10T02:00:00`. SCO raises one issue per impacted record, so a storm produces several issues.

![Humidity issues](docs/issues-humidity.png)
![Data Integration](docs/Integration.png)

### 4. Warehouse dashboard

Six tiles on the Workbench Dashboard: five KPI tiles, each split by a breakdown so Sam sees where the problem is (by supplier, by late status, by product), plus a table of the stock lots:

| Tile | KPI | Rule |
|---|---|---|
| Supplier On-Time % | `SupplierOnTimeDelivery` | see Task 1 |
| Late Sales Orders | `LateSalesOrders` | order whose committed delivery date has passed and either a shipment arrived after it (946) or it is not closed (89) |
| Stock Expiring in 21 Days | `ExpiringInventoryPct` | share of stock quantity expiring from Dec 11, 2026 to Jan 1, 2027: 61,189 of 122,783 units |
| Stock Already Expired | `ExpiredInventoryPct` | share of stock quantity already past its expiry date: 5,091 units in 8 lots |
| Revenue by Product | `RevenueByProduct` | sum of sales order line values |

Cubes behind them: `LateOrderCube`, `ExpiringInventoryCube`, plus SCO's built-in `SalesOrderLineCube`. Late-order logic is in `src/HolidayRush/Util/SalesOrder.cls` and the inventory logic in `src/HolidayRush/Util/Inventory.cls`.

![Dashboard](docs/dashboard.png)
![Late orders](docs/kpi-late-orders.png)

## Assumptions

* "Today" is **Friday, December 11, 2026**, the contest snapshot date.
* On-time is judged at day level, against the purchase order's requested delivery date.
* "Expiring too soon" means within 21 days (3 weeks) of today.
* A humidity reading is high at 70% or above.
* The dataset can't be changed. All results above come from the dataset commit pinned in `scripts/install.sh`.

## Known limits

* The Data Integration wizard can build the mapping, but its Deploy needs AWS Bedrock credentials, so data is loaded with `LOAD DATA`.
* SCO raises one issue per high reading, not one per storm.
* In SCO 2026.1 a `GROUP BY` on the `orderStatus` / `status` columns of `SalesOrder` and `SalesShipment` fails to compile (a known SCO bug), so the project doesn't use that query form.
* The dashboard layout isn't created by the installer. The Workbench keeps it in a live SQLite database that is not safe to copy between machines, so the tiles are added by hand (see Dashboard tiles).

## Repository layout

```
scripts/install.sh              one-command install (runs against the contest's SCO)
scripts/make_humidity_csv.py    generates the mock humidity feed
data/humidity_LOC-WARE-001.csv  the generated feed (264 hourly readings)
src/HolidayRush/Install.cls     installer that runs inside SCO
src/HolidayRush/Util/*.cls      delivery, late-order, expiry and humidity rules
src/HolidayRush/API/Lot.cls     next-expiring-lot REST API
src/model/HumidityReading.xml   custom SCO object
src/cubes/*.xml                 four analytics cubes
src/kpis/*.json                 six Business KPI definitions
src/sql/supplier_on_time.sql    plain SQL version of the Task 1 rule
docs/                           screenshots
```

## Demo

<VIDEO LINK, or remove this section if you rely on the written walkthrough above>

## License

MIT