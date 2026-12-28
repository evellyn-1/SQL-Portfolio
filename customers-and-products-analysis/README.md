# Customers and Products Analysis Using SQL

## Kontext
Fiktives Szenario aus der Rolle einer Data Analystin bei einem Händler für
Modellfahrzeuge: Das Management wollte anhand der Verkaufsdaten entscheiden,
welche Produkte nachbestellt werden sollen, wie sich Marketing und Kommunikation
auf das Kundenverhalten abstimmen lassen und wie viel Budget für die
Gewinnung neuer Kund:innen vertretbar ist.

Datengrundlage ist die SQLite-Datenbank `stores.db` (8 Tabellen, u. a. `customers`,
`orders`, `orderdetails`, `products`), bereitgestellt über Dataquest.

## Verwendete SQL-Konzepte
- Korrelierte Unterabfragen (Kennzahl „low stock“ pro Produkt)
- Common Table Expressions (CTE), auch mehrere CTEs in einer Abfrage
- JOINs über drei Tabellen (`orders`, `orderdetails`, `products`)
- Aggregation (SUM, AVG, COUNT) mit GROUP BY
- IN-Operator mit Unterabfragen
- UNION ALL (Überblick über alle Tabellen mit Anzahl Attribute und Zeilen)
- Berechnete Kennzahlen (Umsatz, Gewinn pro Kunde, Customer Lifetime Value)

## Fragestellungen
1. Welche Produkte sollten wir häufiger oder seltener nachbestellen?
2. Wie lassen sich Marketing- und Kommunikationsstrategien auf das Kundenverhalten abstimmen?
3. Wie viel dürfen wir für die Gewinnung neuer Kund:innen ausgeben?

## Beispielabfrage
```sql
WITH
low_stock AS (
SELECT p.productCode,
       ROUND(1.0 * (SELECT SUM(od.quantityOrdered)
                      FROM orderdetails AS od
                     WHERE p.productCode = od.productCode)
             / p.quantityInStock, 2) AS low_stock
  FROM products AS p
 GROUP BY p.productCode
 ORDER BY low_stock DESC
 LIMIT 10
),
product_performance AS (
SELECT productCode,
       SUM(quantityOrdered * priceEach) AS product_performance
  FROM orderdetails
 WHERE productCode IN (SELECT productCode FROM low_stock)
 GROUP BY productCode
)
SELECT pr.productName, pr.productLine
  FROM products AS pr
  JOIN product_performance AS pp
    ON pr.productCode = pp.productCode
 ORDER BY pp.product_performance DESC;
```
Diese Abfrage bestimmt die zehn Produkte, die am nächsten am Ausverkauf sind
(bestellte Menge im Verhältnis zum Lagerbestand), und sortiert sie nach ihrem
Umsatz. So stehen oben die Produkte, bei denen Nachbestellen am meisten bringt.

## Erkenntnisse
- **Nachbestellung:** Der *1968 Ford Mustang* hat unter den fast ausverkauften
  Produkten den höchsten Umsatz und ist damit die wichtigste Nachbestellung,
  gefolgt vom *1928 Mercedes-Benz SSK* und der *1997 BMW F650 ST*. Die
  Produktlinien Motorcycles und Vintage Cars kommen in der Liste am häufigsten vor.
- **Kundenverhalten:** Die beiden profitabelsten Kunden mit Sitz in Madrid
  (Spanien) und San Rafael (USA) tragen mit rund 326'500 bzw. 236'800
  überproportional zum Gewinn bei. Der Gewinnbeitrag des drittplatzierten
  Kunden liegt bereits deutlich tiefer bei rund 72'400.
  Die fünf am wenigsten
  engagierten Kunden mit Bestellungen liegen zwischen etwa 2'600 und 10'900.
  Zusätzlich haben 24 Kund:innen noch nie bestellt. Sie tauchen im Ranking
  nicht auf, weil es auf einem Inner Join mit den Bestellungen beruht.
- **Kundenwert:** Der durchschnittliche Gewinn pro Kunde (Customer Lifetime Value)
  beträgt rund 39'040. Das ist die Grundlage, um ein Budget für die
  Kundengewinnung festzulegen.

## Methodische Hinweise
- SQLite teilt `INTEGER / INTEGER` ganzzahlig. Deshalb wird mit `1.0` bzw. `100.0`
  multipliziert, damit mit Kommazahlen gerechnet wird.
- Abrunden auf zwei Nachkommastellen geht in SQLite über
  `CAST(100.0 * x AS INTEGER) / 100.0`. Bei der Nachbestell-Abfrage wird
  stattdessen `ROUND(..., 2)` verwendet, weil beim Abrunden zwei Produkte auf
  Platz 10 denselben Wert (1.21) hätten und `LIMIT 10` dann willkürlich
  eines auswählt.

## Dateien
- [`customers_products_analyse.sql`](./customers_products_analyse.sql) – vollständige SQL-Abfragen mit Kommentaren

Zum Ausführen der Abfragen wird die SQLite-Datenbank `stores.db` von Dataquest benötigt. Sie ist nicht im Repository enthalten.
