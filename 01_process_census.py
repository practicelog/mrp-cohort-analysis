import pandas as pd
import cohort_helpers
import filename_helpers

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

# TODO: Process csv's directly from UofT census analyzer, regex column names to standardize?

# Step 1: Clean up ctuid naming conventions, rename columns with cohort names
for year in age_by_ct_data:
    print("Cleaning up column names and aggregating gendered counts for census year", str(year))
    raw_data_fname = filename_helpers.get_age_by_ct_raw_fname(year)
    print("Reading", raw_data_fname)
    df = pd.read_csv(raw_data_fname, dtype={'ct_name' : 'str', 'ctuid' : 'str', 'cma_number' : 'str'})

    print("Cleaning up CTUID naming conventions")
    processed_df = pd.DataFrame()
    if 'ctuid' in df.columns:
        processed_df['ctuid'] = df['ctuid']
    else:
        print("Merging CMA number and CT name")
        if((year == 1981) or (year == 1991)):
            processed_df['ctuid'] = df['cma_number'] + "0" + df['ct_name']
        else:
            processed_df['ctuid'] = df['cma_number'] + df['ct_name']
    print("Copying total population count")
    processed_df['pop_total'] = df['pop_total']

    # Rename columns with cohort names
    print("Renaming age group columns with birth-year cohort names")
    age_dict, cohort_dict = cohort_helpers.get_age_and_cohort_dictionaries(year)
    for age_group in age_dict:
        og_col = "pop_" + age_group
        if og_col not in df.columns:
            print("Aggregating female and male population counts for", age_group, "in", year)
            f_col = "pop_f_" + age_group
            m_col = "pop_m_" + age_group
            if f_col in df.columns:
                processed_df[og_col] = df[f_col] + df[m_col]
            else:
                print("No female, male, or combined column found for", age_group, "in", year, ": cohort", age_dict[age_group])
        else:
            processed_df[og_col] = df[og_col]

        cohort_colname = "c_" + age_dict[age_group] + "_in_" + str(year)
        processed_df.rename(columns={og_col : cohort_colname}, inplace=True, errors='ignore')
    age_by_ct_data[year] = processed_df
    unadjusted_counts_fname = filename_helpers.get_cohort_by_ct_unadjusted_counts_fname(year)
    print("Saving unadjusted census tract by cohort counts for census year", year, "to", unadjusted_counts_fname)
    processed_df.to_csv(unadjusted_counts_fname)

# Step 2: Adjust counts by crosswalk tables to convert historical CTs to 2021
for year in age_by_ct_data:
    adjusted_df = pd.DataFrame()
    if (year != 2021):
        print("Adjusting census tract by cohort population counts for", str(year), "to 2021 census tracts")
        crosswalk_fname = filename_helpers.get_crosswalk_fname(year)
        print("Reading crosswalk table", crosswalk_fname)
        crosswalk_table = pd.read_csv(crosswalk_fname,
                                    dtype={'source_ctuid' : 'str', 'target_ctuid' : 'str'})
        crosswalk_table = crosswalk_table.rename(columns={"target_ctuid": "ctuid_2021"})

        print("Merging crosswalk table with population counts for", str(year))
        og_cols = age_by_ct_data[year].columns.drop('ctuid').to_list()
        merged_df = pd.merge(left= age_by_ct_data[year],
                            right= crosswalk_table,
                            how="left",                 # use the CTs in the Toronto CMA in that year, not every single one
                            left_on="ctuid",
                            right_on="source_ctuid")
        
        print("Multiplying population count columns by w_pop")
        for col in og_cols:
            merged_df[col] = merged_df[col] * merged_df['w_pop']
        og_cols.insert(0, 'ctuid_2021')
        counts_df = merged_df[og_cols]

        print("Grouping and summing weighted census year", str(year), "population counts by 2021 CTUID")
        adjusted_df = counts_df.groupby(by= "ctuid_2021").sum()

    else:
        print("Cleaning 2021 population by census tract and cohort data")
        adjusted_df = age_by_ct_data[year].rename(columns={"ctuid": "ctuid_2021"})
        adjusted_df = adjusted_df.set_index('ctuid_2021')
        adjusted_df = adjusted_df.drop(['5350000.00'])
    
    output_fname = filename_helpers.get_cohort_by_ct_adjusted_counts_fname(year)
    print("Saving adjusted census tract population counts by cohort to", output_fname)
    adjusted_df.to_csv(output_fname)


    