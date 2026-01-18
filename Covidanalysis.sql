SELECT COUNT(*) FROM covid_deaths;
SELECT * FROM covid_vaccinations LIMIT 10;


SELECT COUNT(*) FROM covid_vaccinations;

SELECT Location, date, total_cases, new_cases, total_deaths, population FROM covid_deaths order by Location,date;



## Workaround for converting date from varchar to date
ALTER TABLE covid_deaths
ADD COLUMN date_tmp DATE;

UPDATE covid_deaths
SET date_tmp = STR_TO_DATE(date, '%m-%d-%y');

ALTER TABLE covid_deaths
DROP COLUMN date,
CHANGE COLUMN date_tmp date DATE;

SELECT date FROM covid_deaths ORDER BY date LIMIT 10;



Select * from covid_deaths LIMIT 10; 


Select location, date , total_cases, `new_cases`, total_deaths, population from covid_deaths where location ='India';



Select location, MAX(total_cases) AS tot_cases, MAX(total_deaths) AS tot_deaths
from covid_deaths where location is not null group by location order by MAX(total_cases) desc limit 20;

DESCRIBE covid_deaths;


## convert total_deaths from varchar to int
CREATE TABLE covid_deaths_backup AS SELECT * FROM covid_deaths;

SELECT DISTINCT total_deaths
FROM covid_deaths
WHERE total_deaths REGEXP '[^0-9, ]'
LIMIT 50;

SELECT COUNT(*) AS empty_count
FROM covid_deaths
WHERE total_deaths IS NULL OR TRIM(total_deaths) = '';


ALTER TABLE covid_deaths
ADD COLUMN total_deaths_tmp BIGINT;


UPDATE covid_deaths
SET total_deaths_tmp =
  CASE
    WHEN TRIM(total_deaths) = '' THEN NULL
    ELSE CAST(REPLACE(total_deaths, ',', '') AS UNSIGNED)
  END;
  

SELECT COUNT(*) AS null_parsed FROM covid_deaths WHERE total_deaths_tmp IS NULL;
-- view a few converted rows
SELECT total_deaths, total_deaths_tmp FROM covid_deaths LIMIT 10;

SELECT total_deaths FROM covid_deaths WHERE total_deaths_tmp IS NULL LIMIT 50;


ALTER TABLE covid_deaths
DROP COLUMN total_deaths,
CHANGE COLUMN total_deaths_tmp total_deaths BIGINT;

ALTER TABLE covid_deaths ADD INDEX idx_total_deaths (total_deaths);


##percentage of total cases and deaths / how many people infected
Select location, MAX(total_cases),population, MAX((total_cases/population)*100) as ppi from covid_deaths Group by location,population order by ppi desc; 


Select location, MAX(total_cases) as tot_cases, MAX(total_deaths) as tot_deaths,ROUND(MAX(total_deaths)/Nullif(MAX(total_cases),0)*100,2) as death_cnt from covid_deaths where continent is not null group by location having MAX(total_cases)> 100000 order by death_cnt LIMIT 10; 


##this gives one number for India
SELECT AVG(new_cases)
FROM covid_deaths
WHERE location = 'India';

##I want average for each dayy
##Use window function - look at nearby rows while not collapsing the table
Select location, date, new_cases, ROW_NUMBER() OVER() AS rn
FROM covid_deaths where location='India' order by date;


Select location, date, new_cases, ROW_NUMBER() OVER(PARTITION by location ORDER BY date ROWS BETWEEN 6 PRECEEDING AND CURRENT ROW) AS rn
FROM covid_deaths order by date,location;

Select location, date, total_deaths, AVG(total_deaths) OVER(PARTITION by location ORDER BY date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS total_deaths_7day_avg
FROM covid_deaths where location='India' order by date,location;



#Countries with highest death count per population
Select location, MAX(total_deaths) as Deaths,MAX(population), ROUND(MAX(total_deaths)/population*100,4) as deathpercentage from covid_deaths where continent is not null group by location, population order by deathpercentage desc;


#We will see global numbers
Select date, SUM(new_cases) as total_cases, SUM(total_deaths) as total_deaths , ROUND(SUM(total_deaths)/SUM(total_cases)*100,2) as death_percentage from covid_deaths group by date order by death_percentage desc;





##COVID VACCINATION DATA EXPLORATION

Select * from covid_deaths LIMIT 10;
Select location, new_vaccinations from covid_vaccinations where location like 'Albania';

ALTER TABLE covid_vaccinations
ADD COLUMN date_tmp DATE;

UPDATE covid_vaccinations
SET date_tmp = STR_TO_DATE(date, '%m-%d-%y');

ALTER TABLE covid_vaccinations
DROP COLUMN date,
CHANGE COLUMN date_tmp date DATE;


#Total population vs Vaccinations
 
with PopvsVac AS (
Select dea.continent, dea.date, dea.location, dea.population, vac.new_vaccinations, SUM(dea.new_vaccinations) OVER(Partition by dea.location Order by dea.location, dea.date) as RollingPeopleVaccinated
from covid_deaths dea 
Join covid_vaccinations vac
on dea.location = vac.location
and dea.date = vac.date
Where dea.continent is not null
)
select *,ROUND((RollingPeopleVaccinated/population)*100,2) as avg from PopvsVac



##One row of rn
 
with PopvsVac AS (
Select dea.continent, dea.date, dea.location, dea.population,dea.total_cases, vac.new_vaccinations, SUM(dea.new_vaccinations) OVER(Partition by dea.location Order by dea.location, dea.date) as RollingPeopleVaccinated
from covid_deaths dea 
Join covid_vaccinations vac
on dea.location = vac.location
and dea.date = vac.date
Where dea.continent is not null
),
LastRowPerCountry AS ( select *, Row_Number() OVER ( Partition by location order by date desc) AS rn FROM PopvsVac)
select `location`,date, population,total_cases, RollingPeopleVaccinated, ROUND((RollingPeopleVaccinated/population)*100,2) as PercentageofPeopleVaccinated, ROUND((total_cases/population)*100,2) as EffectiveVaccination from LastRowPerCountry where rn=1 Order by EffectiveVaccination desc;




