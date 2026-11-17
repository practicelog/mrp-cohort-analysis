FIRST_CENSUS_YEAR = 1986
LAST_CENSUS_YEAR = 2021

def get_age_and_cohort_dictionaries(year):
    floor_ages = range(0,100,5)
    cieling_ages = [x + 4 for x in floor_ages]
    cieling_years = [year - x for x in floor_ages]
    floor_years = [year - x for x in cieling_ages]
    ages_cohort = {}
    cohort_ages = {}
    for i in range(len(floor_ages)):
        age_range = str(floor_ages[i]) + "_" + str(cieling_ages[i])
        cohort = str(floor_years[i]) + "_" + str(cieling_years[i])
        ages_cohort[age_range] = cohort
        cohort_ages[cohort] = age_range
    return ages_cohort, cohort_ages

def get_years_range():
    return range(FIRST_CENSUS_YEAR,LAST_CENSUS_YEAR + 1, 5)