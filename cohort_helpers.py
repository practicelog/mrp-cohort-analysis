def get_cohort_lists(year):
    floor_ages = range(0,100,5)  # floor ages -> cieling birth years
    cieling_birth_years = [year - x for x in floor_ages]
    floor_birth_years = [x - 4 for x in cieling_birth_years]
    cohort_list = []
    for i in range(len(floor_birth_years)):
        cohort_name = str(floor_birth_years[i]) + "_" + str(cieling_birth_years[i]) 
        cohort_list.append(cohort_name)
        cohort_list.sort()
    return cohort_list

def get_age_list():
    cieling_ages = range(4,100,5)
    floor_ages = [x - 4 for x in cieling_ages]
    age_list = []
    for i in range(len(cieling_ages)):
        age_name = str(floor_ages[i]) + "_" + str(cieling_ages[i]) 
        age_list.append(age_name)
        age_list.sort()
    return age_list
