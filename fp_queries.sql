-- =====================================================
-- Фінальний проєкт. SQL — Pandemic dataset
-- Автор: Сергiй Мощенков
-- Dataset: 10520 records, infectious diseases by country/year
-- =====================================================


-- =====================================================
-- Завдання 1. Створення схеми та імпорт даних
-- =====================================================

DROP SCHEMA IF EXISTS pandemic;
CREATE SCHEMA pandemic
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE pandemic;

-- ---------------------------------------------------------------
-- ДАЛІ:
-- 1. У лівій панелі Schemas розкрити pandemic → Tables.
-- 2. Правий клік на Tables → Table Data Import Wizard.
-- 3. Обрати файл infectious_cases.csv.
-- 4. Створити нову таблицю з назвою infectious_cases.
-- 5. Завершити імпорт (~10520 рядків).
--
-- Колонки після імпорту:
--   Entity, Code, Year, Number_yaws, polio_cases, cases_guinea_worm,
--   Number_rabies, Number_malaria, Number_hiv, Number_tuberculosis,
--   Number_smallpox, Number_cholera_cases
-- ---------------------------------------------------------------

SELECT * FROM infectious_cases LIMIT 20;
SELECT COUNT(*) AS total_rows FROM infectious_cases;


-- =====================================================
-- Завдання 2. Нормалізація до 3 НФ
-- =====================================================

-- Проблема: атрибути Entity та Code повторюються в кожному рядку,
-- хоча Entity функціонально визначає Code (1 країна → 1 код).
-- Це порушує 3 НФ (наявна транзитивна залежність).
--
-- Рішення: винести Entity + Code в окрему таблицю-довідник
-- та замінити їх у основній таблиці на FK (entity_id).

-- ---- Таблиця-довідник унікальних сутностей ----
DROP TABLE IF EXISTS entities;
CREATE TABLE entities (
    id     INT AUTO_INCREMENT PRIMARY KEY,
    entity VARCHAR(100) NOT NULL,
    code   VARCHAR(10),
    UNIQUE KEY uq_entity_code (entity, code)
);

INSERT INTO entities (entity, code)
SELECT DISTINCT Entity, NULLIF(Code, '')
FROM infectious_cases;

-- ---- Нормалізована таблиця випадків з FK ----
DROP TABLE IF EXISTS cases_normalized;
CREATE TABLE cases_normalized (
    id                    INT AUTO_INCREMENT PRIMARY KEY,
    entity_id             INT,
    year                  INT,
    number_yaws           VARCHAR(50),
    polio_cases           VARCHAR(50),
    cases_guinea_worm     VARCHAR(50),
    number_rabies         VARCHAR(50),
    number_malaria        VARCHAR(50),
    number_hiv            VARCHAR(50),
    number_tuberculosis   VARCHAR(50),
    number_smallpox       VARCHAR(50),
    number_cholera_cases  VARCHAR(50),
    FOREIGN KEY (entity_id) REFERENCES entities(id)
);

INSERT INTO cases_normalized
    (entity_id, year, number_yaws, polio_cases, cases_guinea_worm,
     number_rabies, number_malaria, number_hiv,
     number_tuberculosis, number_smallpox, number_cholera_cases)
SELECT e.id,
       ic.Year,
       ic.Number_yaws,
       ic.polio_cases,
       ic.cases_guinea_worm,
       ic.Number_rabies,
       ic.Number_malaria,
       ic.Number_hiv,
       ic.Number_tuberculosis,
       ic.Number_smallpox,
       ic.Number_cholera_cases
FROM infectious_cases ic
JOIN entities e
  ON ic.Entity = e.entity
 AND ((ic.Code = e.code) OR (ic.Code = '' AND e.code IS NULL));

-- ---- Перевірочні запити ----
SELECT COUNT(*) AS original_count    FROM infectious_cases;
SELECT COUNT(*) AS normalized_count  FROM cases_normalized;
SELECT COUNT(*) AS entities_count    FROM entities;

SELECT * FROM entities LIMIT 10;
SELECT * FROM cases_normalized LIMIT 10;


-- =====================================================
-- Завдання 3. Аналіз даних — статистика Number_rabies
-- =====================================================

-- Для кожної унікальної комбінації Entity/Code порахувати
-- AVG, MIN, MAX, SUM для Number_rabies. Виключити порожні
-- значення. Сортувати за AVG спаданням, обмежити 10 рядками.

SELECT ic.Entity,
       ic.Code,
       AVG(CAST(ic.Number_rabies AS DECIMAL(20,5))) AS avg_rabies,
       MIN(CAST(ic.Number_rabies AS DECIMAL(20,5))) AS min_rabies,
       MAX(CAST(ic.Number_rabies AS DECIMAL(20,5))) AS max_rabies,
       SUM(CAST(ic.Number_rabies AS DECIMAL(20,5))) AS sum_rabies
FROM infectious_cases ic
WHERE ic.Number_rabies IS NOT NULL
  AND ic.Number_rabies <> ''
GROUP BY ic.Entity, ic.Code
ORDER BY avg_rabies DESC
LIMIT 10;


-- =====================================================
-- Завдання 4. Колонка різниці в роках
-- =====================================================

-- Для атрибута Year побудувати:
--   1) дату 1 січня відповідного року (MAKEDATE),
--   2) поточну дату (CURDATE),
--   3) різницю в роках між ними (TIMESTAMPDIFF).

SELECT Year,
       MAKEDATE(Year, 1)                                  AS first_january,
       CURDATE()                                          AS today,
       TIMESTAMPDIFF(YEAR, MAKEDATE(Year, 1), CURDATE())  AS years_diff
FROM infectious_cases
GROUP BY Year
ORDER BY Year;


-- =====================================================
-- Завдання 5. Власна функція
-- =====================================================

-- Функція приймає рік (INT) і повертає різницю в роках
-- між поточною датою та 1 січня цього року.

DROP FUNCTION IF EXISTS years_since_year;

DELIMITER //

CREATE FUNCTION years_since_year(p_year INT)
RETURNS INT
DETERMINISTIC
BEGIN
    RETURN TIMESTAMPDIFF(YEAR, MAKEDATE(p_year, 1), CURDATE());
END //

DELIMITER ;

-- Застосування функції
SELECT Year,
       years_since_year(Year) AS years_diff
FROM infectious_cases
GROUP BY Year
ORDER BY Year;
