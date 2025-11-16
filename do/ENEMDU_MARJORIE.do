*******************************************************
*           MODELO PROBIT - ENEMDU 2024               *
* Determinantes de ganar más del salario mínimo vital *
* NOMBRE: 					                          *
* FECHA: Noviembre 2024                               *
*******************************************************
* ============================================================
* 0. CONFIGURACIÓN INICIAL
* ============================================================
clear all
set more off
set linesize 120

* Directorio de trabajo
cd "C:\Users\USER\Documents\ENEMDU_MARJORIE\data"

* Cargar base de datos
import spss "BDDenemdu_personas_2024_anual.sav", clear case(lower)

* ============================================================
* 1. EXPLORACIÓN INICIAL DEL CONJUNTO DE DATOS
* ============================================================
describe
summarize

* Información sobre población ocupada
tab empleo, missing
tab condact, missing

* ============================================================
* 2. LIMPIEZA Y FILTRADO DE DATOS
* ============================================================

* 2.1 Filtrar solo población ocupada (15 años o más con empleo)
keep if empleo == 1
drop if p03 < 15

* 2.2 Identificar y eliminar valores missing/outliers
* Ingreso laboral: valores 999999, -1 son missing
replace ingrl = . if ingrl == 999999 | ingrl == -1 | ingrl < 0

* Edad: valores 98, 99 son códigos de missing
replace p03 = . if p03 >= 98

* Años trabajando: valores mayores a 70 son inconsistentes
replace p45 = . if p45 > 70 | p45 == 99

* Horas de trabajo: valores mayores a 100 son outliers
replace p51a = . if p51a > 100 | p51a == 999

* Estado civil: verificar códigos válidos (1-6)
tab p06, missing

* Nivel de instrucción: verificar códigos válidos (1-10)
tab p10a, missing

* 2.3 Eliminar observaciones con missing en variables clave
drop if missing(ingrl)
drop if missing(p02)
drop if missing(p03)
drop if missing(p10a)
drop if missing(p51a)
drop if missing(area)

* ============================================================
* 3. CREACIÓN Y TRANSFORMACIÓN DE VARIABLES
* ============================================================

* 3.1 VARIABLE DEPENDIENTE
* Binaria: 1 si gana más del Salario Básico Unificado 2024 (USD 460)
gen ganar_mas_sbu = (ingrl > 460) if !missing(ingrl)
label variable ganar_mas_sbu "Gana más del SBU ($460)"
label define lab_sbu 0 "No gana más SBU" 1 "Gana más SBU"
label values ganar_mas_sbu lab_sbu

* 3.2 VARIABLES DE CAPITAL HUMANO

* Educación: Recodificar en categorías significativas
* 1=Ninguno, 2-3=Inicial, 4-5=Básica, 6-7=Secundaria, 8-9=Superior, 10=Postgrado
gen educacion = .
replace educacion = 1 if p10a == 1                      // Sin educación
replace educacion = 2 if inlist(p10a, 2, 3)            // Inicial
replace educacion = 3 if inlist(p10a, 4, 5)            // Básica
replace educacion = 4 if inlist(p10a, 6, 7)            // Secundaria
replace educacion = 5 if inlist(p10a, 8, 9)            // Superior
replace educacion = 6 if p10a == 10                     // Postgrado
label variable educacion "Nivel educativo"
label define lab_educ 1 "Sin educación" 2 "Inicial" 3 "Básica" ///
    4 "Secundaria" 5 "Superior" 6 "Postgrado"
label values educacion lab_educ

* Experiencia laboral (años trabajando)
gen experiencia = p45
replace experiencia = 0 if missing(experiencia)
label variable experiencia "Años de experiencia laboral"

* Experiencia al cuadrado (efecto no lineal - ecuación de Mincer)
gen experiencia2 = experiencia^2
label variable experiencia2 "Experiencia al cuadrado"

* Horas de trabajo semanal
gen horas_trab = p51a
label variable horas_trab "Horas trabajadas por semana"

* 3.3 VARIABLES DE DISCRIMINACIÓN

* Género: Dummy para mujer (1=Mujer, 0=Hombre)
gen mujer = (p02 == 2) if !missing(p02)
label variable mujer "Mujer"
label define lab_mujer 0 "Hombre" 1 "Mujer"
label values mujer lab_mujer

* Estado civil: Dummy para casado/unión libre (estabilidad familiar)
gen casado = 0
replace casado = 1 if inlist(p06, 1, 5)  // 1=Casado, 5=Unión libre
label variable casado "Casado o unión libre"
label define lab_casado 0 "Otro estado civil" 1 "Casado/Unión libre"
label values casado lab_casado

* 3.4 VARIABLES DE ESTRUCTURA DEL MERCADO LABORAL

* Sector formal: Empleados privados, públicos y patronos
* Informal: cuenta propia, trabajadores familiares no remunerados, domésticos
gen formal = 0
replace formal = 1 if inlist(p42, 1, 2, 5)  // 1=Empleado gobierno, 2=Empleado privado, 5=Patrono
label variable formal "Trabaja en sector formal"
label define lab_formal 0 "Sector informal" 1 "Sector formal"
label values formal lab_formal

* Área geográfica (1=Urbana, 2=Rural)
gen urbano = (area == 1) if !missing(area)
label variable urbano "Área urbana"
label define lab_area 0 "Rural" 1 "Urbano"
label values urbano lab_area

* 3.5 VARIABLES DE CONTROL ADICIONALES

* Edad
gen edad = p03
label variable edad "Edad en años"

* Edad al cuadrado (efecto no lineal)
gen edad2 = edad^2
label variable edad2 "Edad al cuadrado"

* ============================================================
* 4. ESTADÍSTICAS DESCRIPTIVAS
* ============================================================

* Resumen de variable dependiente
tab ganar_mas_sbu, missing
tab ganar_mas_sbu, summarize(ingrl)

* Resumen de variables independientes
summarize edad experiencia horas_trab ingrl, detail
tab educacion, missing
tab mujer, missing
tab casado, missing
tab formal, missing
tab urbano, missing

* Tabulaciones cruzadas
tab educacion ganar_mas_sbu, row nofreq
tab mujer ganar_mas_sbu, row nofreq
tab formal ganar_mas_sbu, row nofreq
tab urbano ganar_mas_sbu, row nofreq

* Correlaciones
pwcorr ganar_mas_sbu educacion experiencia horas_trab mujer ///
    casado formal urbano, star(0.05)

* ============================================================
* 5. ESTIMACIÓN DE MODELOS PROBIT
* ============================================================

* MODELO 1: Solo Capital Humano (Modelo Base de Mincer)
* Justificación teórica: Teoría del Capital Humano (Becker, 1964)
probit ganar_mas_sbu i.educacion experiencia experiencia2 horas_trab
estimates store m1
estat classification
lstat
margins, dydx(*)

* MODELO 2: Capital Humano + Género
* Justificación: Teoría de Discriminación Salarial (Arrow, 1973)
probit ganar_mas_sbu i.educacion experiencia experiencia2 horas_trab mujer
estimates store m2
estat classification
lstat
margins, dydx(*)

* MODELO 3: Capital Humano + Género + Estado Civil
* Justificación: Estabilidad familiar afecta productividad y salarios
probit ganar_mas_sbu i.educacion experiencia experiencia2 horas_trab ///
    mujer casado
estimates store m3
estat classification
lstat
margins, dydx(*)

* MODELO 4: Modelo Completo (sin interacciones)
* Justificación: Modelo integral que incorpora capital humano, 
* discriminación y estructura del mercado laboral
probit ganar_mas_sbu i.educacion experiencia experiencia2 horas_trab ///
    mujer casado formal urbano
estimates store m4
estat classification
lstat
margins, dydx(*)

* MODELO 5: Con Interacciones (Educación * Género)
* Justificación: Los retornos a la educación pueden diferir por género
* (Discriminación en retornos al capital humano)
probit ganar_mas_sbu i.educacion##mujer experiencia experiencia2 ///
    horas_trab casado formal urbano
estimates store m5
estat classification
lstat
margins mujer, dydx(educacion)

* ============================================================
* 6. COMPARACIÓN DE MODELOS
* ============================================================

* Tabla comparativa de resultados
estimates table m1 m2 m3 m4 m5, b(%9.4f) se stats(N ll aic bic)

* Test de razón de verosimilitud (LR test) para modelos anidados
* Comparar M1 vs M2 (agregar género)
lrtest m1 m2

* Comparar M2 vs M3 (agregar estado civil)
lrtest m2 m3

* Comparar M3 vs M4 (agregar formal y urbano)
lrtest m3 m4

* Comparar M4 vs M5 (agregar interacciones)
lrtest m4 m5

* ============================================================
* 7. PRUEBAS DE ESPECIFICACIÓN
* ============================================================

* PRUEBA 1: Link Test (prueba de especificación)
* H0: El modelo está correctamente especificado
quietly probit ganar_mas_sbu i.educacion experiencia experiencia2 ///
    horas_trab mujer casado formal urbano
linktest

* PRUEBA 2: Test de Hosmer-Lemeshow (bondad de ajuste)
quietly probit ganar_mas_sbu i.educacion experiencia experiencia2 ///
    horas_trab mujer casado formal urbano
estat gof, group(10)

* PRUEBA 3: Curva ROC y área bajo la curva
quietly probit ganar_mas_sbu i.educacion experiencia experiencia2 ///
    horas_trab mujer casado formal urbano
lroc

* ============================================================
* 8. EFECTOS MARGINALES DEL MODELO SELECCIONADO
* ============================================================

* Restaurar el modelo 4 (modelo completo) como mejor especificado
estimates restore m4

* Efectos marginales promedio (AME)
margins, dydx(*) post
estimates store ame_m4

* Efectos marginales en el promedio (MEM)
margins, dydx(*) atmeans post
estimates store mem_m4

* Efectos marginales por nivel educativo
margins educacion, atmeans

* Efectos marginales por género
margins mujer, atmeans

* Efectos marginales por sector (formal vs informal)
margins formal, atmeans

* ============================================================
* 9. PREDICCIONES Y MATRIZ DE CONFUSIÓN
* ============================================================

* Restaurar modelo 4
quietly probit ganar_mas_sbu i.educacion experiencia experiencia2 ///
    horas_trab mujer casado formal urbano

* Generar probabilidades predichas
predict prob_sbu, pr
label variable prob_sbu "Probabilidad de ganar más del SBU"

* Generar predicción binaria (punto de corte = 0.5)
gen pred_sbu = (prob_sbu >= 0.5)
label variable pred_sbu "Predicción: Gana más del SBU"

* Matriz de confusión
tab ganar_mas_sbu pred_sbu, row col

* Sensibilidad y especificidad
lsens, genprob(p) gensens(sens) genspec(spec)
lsens, xline(0.5)

* Punto de corte óptimo (maximiza sensibilidad + especificidad)
lsens

* ============================================================
* 10. DIAGNÓSTICO ADICIONAL
* ============================================================

* Verificar multicolinealidad (VIF no disponible directamente en probit)
* Usar regresión lineal auxiliar para verificar
quietly reg ganar_mas_sbu i.educacion experiencia experiencia2 ///
    horas_trab mujer casado formal urbano
estat vif

* Residuos de Pearson
quietly probit ganar_mas_sbu i.educacion experiencia experiencia2 ///
    horas_trab mujer casado formal urbano
predict pearson_resid, res
histogram pearson_resid, normal name(resid_hist, replace)

* ============================================================
* 11. RESULTADOS FINALES Y EXPORTACIÓN
* ============================================================

* Tabla final con modelo seleccionado
estimates restore m4
probit, coef

* Exportar tabla de resultados
esttab m1 m2 m3 m4 m5 using "resultados_probit.csv", ///
    b(3) se(3) r2 ar2 aic bic scalar(N ll) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    mtitles("M1: Capital Humano" "M2: +Género" "M3: +Estado Civil" ///
    "M4: Completo" "M5: +Interacciones") ///
    title("Modelos Probit: Determinantes de ganar más del SBU") ///
    replace

* Guardar dataset procesado
save "enemdu2024_procesada.dta", replace

* ============================================================
* FIN DEL CÓDIGO
* ============================================================

/*
INTERPRETACIÓN PRELIMINAR (completar después de ejecutar):

1. Variables significativas esperadas:
   - Educación: Signo positivo (mayor educación → mayor probabilidad)
   - Experiencia: Signo positivo con efecto decreciente (experiencia²<0)
   - Horas trabajadas: Signo positivo
   - Mujer: Signo negativo (brecha de género)
   - Formal: Signo positivo (sector formal paga mejor)
   - Urbano: Signo positivo (mejores salarios en áreas urbanas)

2. Modelo mejor especificado: Se seleccionará basándose en:
   - LR tests significativos
   - Menores AIC y BIC
   - Mayor Pseudo R²
   - Link test no significativo (_hatsq)
   - Mayor porcentaje de clasificación correcta

3. Pruebas de robustez:
   - Verificar sensibilidad a punto de corte
   - Analizar residuos
   - Verificar ausencia de multicolinealidad

REFERENCIAS:
- Becker, G. (1964). Human Capital. University of Chicago Press.
- Mincer, J. (1974). Schooling, Experience, and Earnings.
- Linthon, D. & Méndez, L. (2022). Descomposición de la brecha salarial 
  de género en el Ecuador. REMEF, 17(1).
*/