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

## CTEs: la idea

Una CTE es un resultado intermedio al que se le pone nombre dentro del WITH, para luego usarlo como si fuera una tabla en el SELECT de abajo. Conviene cuando primero hay que calcular algo (por ejemplo, el total por cliente) y luego usar ese resultado (contar los que superan 5,000). Solo existe durante esa consulta.

### Ejemplo: clientes con más de 5,000 en compras

```sql
WITH ventas_por_cliente AS (
    SELECT CustomerKey, SUM(SalesAmount) AS total
    FROM dbo.FactInternetSales
    GROUP BY CustomerKey
)
SELECT COUNT(*) AS clientes_grandes
FROM ventas_por_cliente
WHERE total > 5000;
```

Resultado: 1,732 clientes.

## Índices y planes de ejecución

Scan recorre toda la tabla; Seek usa un índice cuya primera columna es la que filtro y va directo a las filas buscadas. El índice sobre CustomerKey mejoró la consulta porque redujo las lecturas lógicas de 1,249 a 3.

### Experimento: buscar un cliente

```sql
SET STATISTICS IO ON;
SELECT SalesOrderNumber, SalesOrderLineNumber, SalesAmount
FROM dbo.FactInternetSales
WHERE CustomerKey = 11000;
```

| Escenario | Operador | Lecturas lógicas |
|---|---|---|
| Sin índice sobre `CustomerKey` | Clustered Index Scan | 1,249 |
| Con índice nonclustered | Index Seek | 3 |

El índice creado:

```sql
CREATE NONCLUSTERED INDEX IX_FactInternetSales_CustomerKey
ON dbo.FactInternetSales (CustomerKey)
INCLUDE (SalesAmount, OrderQuantity);
```

### Key Lookup

Un Key Lookup ocurre cuando el índice encuentra las filas, pero la consulta pide una columna que no está en el índice, y SQL Server debe ir a la tabla a buscarla fila por fila. Lo eliminé agregando esa columna al INCLUDE del índice, que quedó cubriente.