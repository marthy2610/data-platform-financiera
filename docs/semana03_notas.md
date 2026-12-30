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