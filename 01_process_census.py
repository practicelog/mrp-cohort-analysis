import pandas as pd
import cohort_helpers

age_by_ct_data = {
    1981 : pd.DataFrame(), 
    1986 : pd.DataFrame(), 
    1991 : pd.DataFrame(), 
    1996 : pd.DataFrame(), 
    2001 : pd.DataFrame(), 
    2006 : pd.DataFrame(), 
    2011 : pd.DataFrame(), 
    2016 : pd.DataFrame(), 
    2021 : pd.DataFrame()
}

# TODO: Process csv's directly from UofT census analyzer, regex column names to standardize. Clip CTs to CMA boundaries at the time.

# Step 1: Clean up ctuid naming conventions, rename columns with cohort names
for year in age_by_ct_data:
    raw_data_fname = "data/age-by-ct/" + str(year) + ".csv"
    df = pd.read_csv(raw_data_fname, dtype={'ct_name' : 'str', 'ctuid' : 'str', 'cma_number' : 'str'})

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

    # Rename columns with cohort names
    age_dict, cohort_dict = cohort_helpers.get_age_and_cohort_dictionaries(year)
    for age_group in age_dict:
        og_col = "pop_" + age_group

        if og_col not in df.columns:
            f_col = "pop_f_" + age_group
            m_col = "pop_m_" + age_group
            if f_col in df.columns:
                processed_df[og_col] = df[f_col] + df[m_col]
        else:
            processed_df[og_col] = df[og_col]

        cohort_colname = "c_" + age_dict[age_group] + "_in_" + str(year)
        processed_df.rename(columns={og_col : cohort_colname}, inplace=True, errors='ignore')
    age_by_ct_data[year] = processed_df
    unadjusted_counts_fname = 'data/output/unadjusted-age-by-ct/' + str(year) + ".csv"
    processed_df.to_csv(unadjusted_counts_fname)

# Step 2: Adjust counts by crosswalk tables to convert historical CTs to 2021
adjusted_age_by_ct_data = {
    1981 : pd.DataFrame(), 
    1986 : pd.DataFrame(), 
    1991 : pd.DataFrame(), 
    1996 : pd.DataFrame(), 
    2001 : pd.DataFrame(), 
    2006 : pd.DataFrame(), 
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
                            how="left",                 # use the CTs in the Toronto CMA in that year, not every single one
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
        adjusted_df = adjusted_df.drop(['5350000.00'])
        adjusted_age_by_ct_data[year] = adjusted_df

# Step 4: Save to CSV 
for year in adjusted_age_by_ct_data:
    output_fname = './data/output/adjusted-age-by-ct/' + str(year) + '.csv'
    adjusted_age_by_ct_data[year].to_csv(output_fname)

    