import pandas as pd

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

# TODO: Process csv's directly from UofT census analyzer, regex column names to standardize

# Step 1: Clean up ctuid naming conventions, rename columns with cohort names
for year in age_by_ct_data:
    fname = "data/age-by-ct/" + str(year) + ".csv"
    fname = "data/age-by-ct/" + str(year) + ".csv"
    df = pd.read_csv(fname, dtype={'ct_name' : 'str', 'ctuid' : 'str', 'cma_number' : 'str'})

    # Clean up ctuid naming conventions
    processed_df = pd.DataFrame()
    if 'ctuid' in df.columns:
        processed_df['ctuid'] = df['ctuid']
    else:
        if((year == 1981) or (year == 1991)):
            processed_df['ctuid'] = df['cma_number'] + "0" + df['ct_name']
        else:
            processed_df['ctuid'] = df['cma_number'] + df['ct_name']
    processed_df['pop_total'] = df['pop_total']

    # rename columns with cohort names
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

        cohort_colname = "c_" + str(floor_birth_years[cohort]) + "_" + str(cieling_birth_years[cohort]) + "_in_" + str(year)
        processed_df.rename(columns={og_col : cohort_colname}, inplace=True, errors='ignore')
    age_by_ct_data[year] = processed_df

# Step 2: Adjust counts by crosswalk tables to convert historical CTs to 2021
adjusted_age_by_ct_data = {
    1981 : pd.DataFrame(), 
    1986 : pd.DataFrame(), 
    1991 : pd.DataFrame(), 
    1996 : pd.DataFrame(), 
    2001 : pd.DataFrame(), 
    2011 : pd.DataFrame(), 
    2016 : pd.DataFrame(), 
    2021 : pd.DataFrame()
}
for year in age_by_ct_data:
    adjusted_df = pd.DataFrame()
    if (year != 2021):
        crosswalk_fname = "data/crosswalk-tables/ct_" + str(year) + "_2021.csv"
        crosswalk_table = pd.read_csv(crosswalk_fname,
                                    dtype={'source_ctuid' : 'str', 'target_ctuid' : 'str'})
        crosswalk_table = crosswalk_table.rename(columns={"target_ctuid": "ctuid_2021"})

        og_cols = age_by_ct_data[year].columns.drop('ctuid').to_list()
        merged_df = pd.merge(left= age_by_ct_data[year],
                            right= crosswalk_table,
                            how="left",
                            left_on="ctuid",
                            right_on="source_ctuid")
        for col in og_cols:
            merged_df[col] = merged_df[col] * merged_df['w_pop']
        og_cols.insert(0, 'ctuid_2021')
        counts_df = merged_df[og_cols]
        adjusted_df = counts_df.groupby(by= "ctuid_2021").sum()
        adjusted_age_by_ct_data[year] = adjusted_df

    else:
        adjusted_df = age_by_ct_data[year].rename(columns={"ctuid": "ctuid_2021"})
        adjusted_df = adjusted_df.set_index('ctuid_2021')
        adjusted_age_by_ct_data[year] = adjusted_df

# Step 3: Select only the Toronto CMA (the boundaries changed over time, so previous steps use all Ontario CTs)

# Step 4: Save to CSV 
for year in adjusted_age_by_ct_data:
    output_fname = './data/output/age-by-ct/' + str(year) + '.csv'
    adjusted_age_by_ct_data[year].to_csv(output_fname)

    