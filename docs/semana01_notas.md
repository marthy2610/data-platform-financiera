# Semana 1: OLTP vs. DWH, Fact/Dim, grano y calidad

## OLTP vs. DW
OLTP registra las operaciones diarias del negocio al instante. DW consolida la historia de varias fuentes para analizar tendencias.

## Fact vs. Dim
Fact guarda los eventos del negocio con sus medidas numéricas (monto, cantidad), que luego se suman o promedian en las consultas. Dim guarda el contexto que describe cada evento: qué, quién, dónde y cuándo ocurrió.

## Grano de FactInternetSales
El grano de FactInternetSales es una línea de pedido: cada fila representa un producto dentro de un pedido de venta por internet. Un mismo pedido (SalesOrderNumber) aparece en varias filas, una por cada línea (SalesOrderLineNumber). Para verificarlo, agrupé por ambas columnas y busqué combinaciones con COUNT(*) > 1; la consulta salió vacía, así que no hay líneas duplicadas.

## Ficha de calidad de datos: fechas inválidas en DimProduct

| Campo | Valor |
|---|---|
| **Objeto** | `AdventureWorksDW2022.dbo.DimProduct` |
| **Regla** | La fecha fin debe ser mayor o igual a la fecha inicio (dimensión de calidad: **validez**) |
| **Consulta de control** | `SELECT COUNT(*) FROM dbo.DimProduct WHERE EndDate < StartDate;` |
| **Total de filas** | 606 |
| **Filas que incumplen** | 200 |
| **Tasa de incumplimiento** | 33,00 % |
| **Causa probable** | Defecto conocido del dataset de ejemplo |
| **Acción** | Documentar. En un caso real, corregir en origen o en el ETL |
Opinión: Si se usaran estas fechas para saber qué versión de un producto estaba vigente, el cruce con las ventas no encontraría coincidencias en esas filas, porque ninguna fecha puede estar entre un inicio posterior y un fin anterior. El resultado serían reportes incompletos o con costos y precios erróneos, sin ningún mensaje de error.