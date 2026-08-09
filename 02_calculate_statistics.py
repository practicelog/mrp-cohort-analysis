import pandas as pd
# import numpy as np
import cohort_helpers

# Step 1: Read adjusted cohort counts by census tract
adjusted_ct_data = {
    1981 : pd.DataFrame(), 
    1986 : pd.DataFrame(), 
    1991 : pd.DataFrame(), 
    1996 : pd.DataFrame(), 
    2001 : pd.DataFrame(), 
    2011 : pd.DataFrame(), 
    2016 : pd.DataFrame(), 
    2021 : pd.DataFrame()
}

for year in adjusted_ct_data:
    fname = './data/output/adjusted-age-by-ct/' + str(year) + '.csv'
    adjusted_ct_data[year] = pd.read_csv(fname, index_col='ctuid_2021')

# Step 2: Get whole CMA counts for each cohort in each year
cma_yearly_cohort_pop_totals = {
    1981 : {}, 
    1986 : {}, 
    1991 : {}, 
    1996 : {}, 
    2001 : {}, 
    2011 : {}, 
    2016 : {}, 
    2021 : {} 
}

# Create dataframes to hold proportions
adjusted_ct_proportions_of_cohorts = {
    1981 : pd.DataFrame(), 
    1986 : pd.DataFrame(), 
    1991 : pd.DataFrame(), 
    1996 : pd.DataFrame(), 
    2001 : pd.DataFrame(), 
    2011 : pd.DataFrame(), 
    2016 : pd.DataFrame(), 
    2021 : pd.DataFrame()
}

cohort_counts = {}
cohort_proportions = {}
# Calculate cohort population totals
for year in cma_yearly_cohort_pop_totals:
    for cohort in cohort_helpers.get_cohort_lists(year):
        colname = "c_" + cohort + "_in_" + str(year)
        if(colname in adjusted_ct_data[year].columns.to_list()):
            cma_yearly_cohort_pop_totals[year][cohort] = adjusted_ct_data[year][colname].sum()
            adjusted_ct_proportions_of_cohorts[year][colname] = adjusted_ct_data [year][colname] / adjusted_ct_data[year][colname].sum()
            if (cohort not in cohort_counts.keys()):
                cohort_counts[cohort] = pd.DataFrame()
                cohort_proportions[cohort] = pd.DataFrame()
            cohort_counts[cohort] = pd.merge(cohort_counts[cohort], 
                                             adjusted_ct_data[year][colname], 
                                             how='outer', 
                                             left_index=True,
                                             right_index=True)
            cohort_proportions[cohort] = pd.merge(cohort_proportions[cohort], 
                                                  adjusted_ct_proportions_of_cohorts[year][colname],
                                                  how='outer',
                                                  left_index=True,
                                                  right_index=True)

for year in adjusted_ct_proportions_of_cohorts:
    fname = 'data/output/adjusted-ct-cohort-proportions/' + str(year) + ".csv"
    adjusted_ct_proportions_of_cohorts[year].to_csv(fname)

for cohort in cohort_counts:
    count_fname = 'data/output/cohort-counts/cohort_counts_' + cohort + '.csv'
    proportions_fname = 'data/output/cohort-proportions/cohort_proportions_' + cohort + '.csv'

    cohort_counts[cohort].to_csv(count_fname)
    cohort_proportions[cohort].to_csv(proportions_fname)