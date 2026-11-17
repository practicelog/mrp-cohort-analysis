import pandas as pd
import helpers.filenames as filenames
import helpers.cohorts as cohorts

start_row = 4455803 # start of oshawa
end_row = 7235342   # end of toronto

column_names = ["CENSUS_YEAR",
    "GEO_CODE (POR)",
    "GEO_LEVEL",
    "GEO_NAME",
    "GNR",
    "GNR_LF",
    "DATA_QUALITY_FLAG",
    "ALT_GEO_CODE",
    "DIM: Profile of Census Tracts (2247)",
    "Member ID: Profile of Census Tracts (2247)",
    "Notes: Profile of Census Tracts (2247)",
    "Dim: Sex (3): Member ID: [1]: Total - Sex",
    "Dim: Sex (3): Member ID: [2]: Male",
    "Dim: Sex (3): Member ID: [3]: Female"]


census_profile = pd.read_csv(filenames.get_2016_census_profile_fname(),
                             skiprows=start_row,
                             nrows = (end_row - start_row),
                             names=column_names,
                             dtype = {"GEO_CODE (POR)" : 'str'})

census_profile = census_profile.rename({"GEO_CODE (POR)" : 'ctuid', 
                                        'DIM: Profile of Census Tracts (2247)' : 'feature_raw',
                                        "Dim: Sex (3): Member ID: [1]: Total - Sex" : "count"}, axis=1)



census_profile['feature'] = census_profile['feature_raw'].str.lower().str.replace(" to ", "_").str.replace(" years", "")
census_profile = census_profile[['ctuid', 'feature', "count"]]
census_profile['feature'] = census_profile['feature'].replace({'population, 2016' : 'total'})

ages_cohort, cohort_ages = cohorts.get_age_and_cohort_dictionaries(2016)
ages = list(ages_cohort.keys())
ages.insert(0, 'total')
census_ages = census_profile[census_profile['feature'].isin(ages)]

census_ages = census_ages.set_index([
    'ctuid',
    'feature'
])

census_ages = census_ages.unstack('feature')
age_cols = {x : "pop_" + x for x in ages}
census_ages = census_ages.rename(age_cols, axis=1)
census_ages.columns = census_ages.columns.droplevel()

census_ages = census_ages.replace({"x" : 0,
                                   'F' : 0}) # replace suppressed data with 0

census_ages.to_csv(filenames.get_age_by_census_tract_raw_fname(2016))