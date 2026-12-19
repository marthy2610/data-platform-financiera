# Semana 2: SQL avanzado, window functions e índices

## Window functions: la idea

Una window function calcula un resultado por grupo sin colapsar las filas. Por ejemplo, SUM(SalesAmount) OVER (PARTITION BY CustomerKey) suma todas las líneas de venta de un cliente y repite ese total en cada una de sus filas, conservando el detalle de cada línea. En cambio, GROUP BY CustomerKey devolvería una sola fila por cliente.

### Ejemplo: línea más grande de cada cliente

```sql
WITH ranking_ventas AS (
    SELECT CustomerKey, SalesOrderNumber, SalesOrderLineNumber, SalesAmount,
           ROW_NUMBER() OVER (
               PARTITION BY CustomerKey
               ORDER BY SalesAmount DESC, SalesOrderNumber, SalesOrderLineNumber
           ) AS ranking
    FROM dbo.FactInternetSales
)
SELECT CustomerKey, SalesOrderNumber, SalesOrderLineNumber, SalesAmount
FROM ranking_ventas
WHERE ranking = 1;
```

Resultado: 18,484 filas, una por cliente.