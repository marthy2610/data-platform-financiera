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

## Incidencia: valores `?` en district

| Campo | Valor |
|---|---|
| **Objeto** | `stg.district` (origen `district.csv`) |
| **Regla** | Las columnas numéricas no deben contener texto (dimensiones: **completitud** y **validez**) |
| **Filas que incumplen** | 1 de 77 (distrito 69, Jesenik), 1,30 % |
| **Columnas afectadas** | `A12` (desempleo 1995) y `A15` (delitos 1995) |
| **Tratamiento** | `NULLIF(col, '?')` para convertir a `NULL`, no a 0 |

Se usa NULL y no 0 porque SUM y AVG ignoran los NULL, así que el dato desconocido no entra al cálculo. Un 0 sí entraría y diría falsamente "desempleo cero", bajando el promedio de la región.

## Resultado: riesgo por región

| Región | % por cantidad | % por monto |
|---|---|---|
| north Moravia | 16,24 % | 23,25 % |
| south Moravia | 11,28 % | 15,37 % |
| Prague | 7,59 % | 14,26 % |

Mencionaría primero north Moravia, que lidera en cantidad (16,24 %) y en monto (23,25 %). Prague merece una nota aparte: por cantidad parece sana (7,59 %), pero por monto sube a 14,26 %, porque sus pocos préstamos en problema son grandes. Advertencia: el monto es lo prestado originalmente, no el saldo pendiente, y el estado es una foto actual.