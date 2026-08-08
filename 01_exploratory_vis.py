import pandas as pd

# Step 1: Read and clean census data files
age_by_ct_data = {
    1981 : pd.DataFrame(), 
    1986 : pd.DataFrame(), 
    1991 : pd.DataFrame(), 
    1996 : pd.DataFrame(), 
    2001 : pd.DataFrame(), 
    2011 : pd.DataFrame(), 
    2016 : pd.DataFrame(), 
    2021 : pd.DataFrame()
}

# clean up age counts by year
for year in age_by_ct_data:
    fname = "data/age-by-ct/" + str(year) + ".csv"
    fname = "data/age-by-ct/" + str(year) + ".csv"
    df = pd.read_csv(fname, dtype={'ct_name' : 'str', 'ctuid' : 'str', 'cma_number' : 'str'})

    processed_df = pd.DataFrame()
    if 'ctuid' in df.columns:
        processed_df['ctuid'] = df['ctuid']
    else:
        processed_df['ctuid'] = df['cma_number'] + df['ct_name']

    processed_df['pop_total'] = df['pop_total']
    # DO NEXT: adjust with crosswalk tables

    # create and match cohort column names, calculate proportions
    floor_ages = range(0,100,5)
    cieling_ages = [x + 4 for x in floor_ages]
    cieling_birth_years = [year - x for x in floor_ages]
    floor_birth_years = [x - 4 for x in cieling_birth_years]

    for cohort in range(len(floor_ages)):
        og_col = "pop_" + str(floor_ages[cohort]) + "_" + str(cieling_ages[cohort])

        if og_col not in df.columns:
            f_col = "pop_f_" + str(floor_ages[cohort]) + "_" + str(cieling_ages[cohort])
            m_col = "pop_m_" + str(floor_ages[cohort]) + "_" + str(cieling_ages[cohort])
            if f_col in df.columns:
                processed_df[og_col] = df[f_col] + df[m_col]
        else:
            processed_df[og_col] = df[og_col]

        cohort_colname = "cohort_" + str(floor_birth_years[cohort]) + "_" + str(cieling_birth_years[cohort])
        processed_df.rename(columns={og_col : cohort_colname}, inplace=True, errors='ignore')

        if cohort_colname in processed_df:
            toronto_cma_CTUIDs = ['535000000', '5350000.00', '535000.00']
            cohort_size = processed_df[processed_df['ctuid'].isin(toronto_cma_CTUIDs)][cohort_colname].item()
            cohort_proportion_colname = "prop_of_" + cohort_colname + "_in_ct"
            processed_df[cohort_proportion_colname] = processed_df[cohort_colname] / cohort_size

            ct_proportion_colname = "prop_of_ct_is" + cohort_colname
            processed_df[ct_proportion_colname] = processed_df[cohort_colname] / processed_df['pop_total']
    age_by_ct_data[year] = processed_df
    output_fname = './data/output/age-by-ct/' + year + '.csv'
    processed_df.to_csv(output_fname)

# # reorganize data by cohort - do once adjusted by crosswalk tables
# floor_ages = range(0,100,5)
# cieling_ages = [x + 4 for x in floor_ages]
# cieling_birth_years = [2021 - x for x in floor_ages]
# floor_birth_years = [x - 4 for x in cieling_birth_years]

# cohort_counts = {}
# cohort_proportions = {}
# cohort_proportions_of_cts = {}

# for cohort in range(len(floor_ages)):
#     count_colname = "cohort_" + str(floor_birth_years[cohort]) + "_" + str(cieling_birth_years[cohort])
#     cohort_prop_colname = "prop_of_" + cohort_colname + "_in_ct"
#     ct_prop_colname = "prop_of_ct_is" + cohort_colname
#     cohort_count_df = pd.DataFrame()
#     cohort_proportion_df = pd.DataFrame()
#     cohort_proportion_of_ct_df = pd.DataFrame()
#     for year in age_by_ct_data:
#         census_df = age_by_ct_data[year]
#         if count_colname in census_df:
            
