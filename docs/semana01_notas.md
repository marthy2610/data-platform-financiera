# Semana 1: OLTP vs. DWH, Fact/Dim, grano y calidad

## OLTP vs. DW
OLTP registra las operaciones diarias del negocio al instante. DW consolida la historia de varias fuentes para analizar tendencias.

## Fact vs. Dim
Fact guarda los eventos del negocio con sus medidas numéricas (monto, cantidad), que luego se suman o promedian en las consultas. Dim guarda el contexto que describe cada evento: qué, quién, dónde y cuándo ocurrió.

## Grano de FactInternetSales
El grano de FactInternetSales es una línea de pedido: cada fila representa un producto dentro de un pedido de venta por internet. Un mismo pedido (SalesOrderNumber) aparece en varias filas, una por cada línea (SalesOrderLineNumber). Para verificarlo, agrupé por ambas columnas y busqué combinaciones con COUNT(*) > 1; la consulta salió vacía, así que no hay líneas duplicadas.