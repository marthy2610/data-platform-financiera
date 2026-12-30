# Semana 3: diseño y construcción de mi primer DWH (Berka)

## Las 4 decisiones de Kimball para FactLoan

| Paso | Decisión |
|---|---|
| 1. Proceso de negocio | Concesión de préstamos |
| 2. Grano | Un préstamo concedido (`loan_id`) |
| 3. Dimensiones | DimDate, DimAccount, DimClient, DimDistrict, DimLoanStatus |
| 4. Hechos | Amount, Payments, Duration (semiaditiva) |

El grano es un préstamo concedido, porque cada fila de loan.csv tiene un loan_id único. Lo comprobé buscando loan_id repetidos y no apareció ninguno (0 duplicados). En FactLoan, el PRIMARY KEY sobre LoanID protege ese grano en cada carga.

Diagrama: `diagramas/factloan_estrella_v1.png`

## Staging: carga fiel del origen

Capas: `stg` (copia fiel de los CSV, todo en texto) y `dw` (modelo estrella limpio).

### Incidencia: `payments` multiplicado por 100

| Campo | Valor |
|---|---|
| **Objeto** | Carga de `loan.csv` a `stg.loan` |
| **Problema** | El asistente *Import Flat File* eliminó el punto decimal de `payments` (8033.00 quedó como 803300) |
| **Causa** | Configuración regional de la PC: el punto no se interpretó como decimal |
| **Detección** | Comparación fila a fila contra el CSV original |
| **Corrección** | Cargar con `BULK INSERT` como texto, sin interpretar tipos |
| **Validación** | 682 filas; `SUM(amount)` = 103,261,740 y `SUM(payments)` = 2,858,033, iguales en CSV, `stg.loan` y `dw.FactLoan` |

El conteo de filas (682) coincidía con el origen, pero no basta: solo prueba que no faltan filas, no que los valores sean correctos. Me faltó comparar SUM(payments) contra el CSV; con el error x100, esa suma habría salido cien veces mayor y lo habría delatado. Lección: validar con una suma de control por cada columna numérica, además del conteo.