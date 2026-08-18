import pandas as pd
import geopandas as gpd
# import numpy as np
import cohort_helpers
import matplotlib.pyplot as plt
import numpy as np

# TODO: change dictionaries to lists and collectors

# Step 1: Read adjusted cohort counts by census tract
adjusted_ct_data = {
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

for cohort in adjusted_ct_data:
    fname = './data/output/adjusted-age-by-ct/' + str(cohort) + '.csv'
    adjusted_ct_data[cohort] = pd.read_csv(fname, dtype={'ctuid_2021' : 'str'})
    # adjusted_ct_data[cohort] = pd.read_csv(fname, index_col='ctuid_2021')

all_data = pd.DataFrame(columns=['census_year', 'cohort', 'ctuid_2021', 'statistic'])
for year in adjusted_ct_data:
    this_year_df = adjusted_ct_data[year]
    ages_dict, cohort_dict = cohort_helpers.get_age_and_cohort_dictionaries(year)
    for cohort in cohort_dict.keys():
        cohort_colname = "c_" + cohort + "_in_" + str(year)
        if cohort_colname in this_year_df.columns:
            cohort_counts = this_year_df[['ctuid_2021', cohort_colname]]
            cohort_counts = cohort_counts.rename({cohort_colname : 'statistic'}, axis=1)
            cohort_counts['census_year'] = year
            cohort_counts['cohort'] = cohort
            all_data = pd.concat([all_data, cohort_counts])


# all_data.to_csv('data/output/all_adjusted_ct_cohort_counts.csv')

all_data = all_data.set_index(['census_year', 'cohort', 'ctuid_2021'])

# cohort_in_ct_over_cohort_in_cma = all_data / all_data.groupby(level=['census_year', 'cohort']).sum()
# people_in_ct_over_people_in_cma = all_data.groupby(level=['census_year', 'ctuid_2021']).sum() / all_data.groupby(level=['census_year']).sum()

cohort_in_cma = all_data.groupby(level=['census_year', 'cohort']).sum().replace(0, None)
people_in_ct = all_data.groupby(level=['census_year', 'ctuid_2021']).sum().replace(0, None)
people_in_cma = all_data.groupby(level=['census_year']).sum()

location_quotients = (all_data / cohort_in_cma) / (people_in_ct / people_in_cma)
location_quotients.head()

# location_quotients.to_csv('data/output/ct_location_quotients.csv')
ct_boundaries = gpd.read_file('data/boundaries/ct.gpkg', dtype={'CTUID', 'str'})
ct_boundaries = ct_boundaries.set_index('CTUID')


for cohort in location_quotients.index.get_level_values('cohort').unique():
    lq_cohort = location_quotients[location_quotients.index.get_level_values('cohort') == cohort]
    lq_cohort.index = lq_cohort.index.droplevel('cohort')

    # Line Graphs
    lq_cts = lq_cohort.unstack('ctuid_2021')
    plt_title = 'Location Quotient of ' + cohort + " by Census Tract"
    x_labels = [str(year) + "(" + cohort_helpers.get_age_and_cohort_dictionaries(year)[1][cohort] + ")" for year in lq_cts.index]
    lq_cts.plot(legend=False)
    plt.xticks(ticks=range(len(lq_cts)), labels=x_labels, rotation=90)
    plt_title = 'Location Quotient of ' + cohort + " by Census Tract"
    plt.title(plt_title)
    plt.xlabel('Census Year (Age)')
    plt.ylabel('Location Quotient')
    plt.tight_layout()
    plt_fname = 'data/output/lq-graphs/ct/location_quotient_ct_' + cohort + ".png"
    plt.savefig(plt_fname)
    plt.close()

    # Maps
    lq_years = lq_cohort.unstack('census_year')['statistic']
    new_cols = {x : "census_year_" + str(x) for x in lq_years.columns}
    lq_years = lq_years.rename(new_cols, axis=1)
    lq_years = ct_boundaries.join(lq_years, on='CTUID',how='left')
    
    max_stat = lq_years[new_cols.values()].max().max()
    min_stat = lq_years[new_cols.values()].min().min()
    for year in new_cols.keys():
        col = new_cols[year]
        lq_years[col] = pd.to_numeric(lq_years[col], errors='coerce')
        ax = lq_years.plot(column=col, 
                      legend=True,
                      vmax=max_stat,
                      vmin=min_stat)
        plt_title = 'Location Quotient of ' + cohort + " by Census Tract in " + col
        plt.title(plt_title)

        cma_fname = 'data/boundaries/cma-boundaries/TorontoCMA' + str(year) + ".gpkg"
        cma_boundary = gpd.read_file(cma_fname).to_crs(ct_boundaries.crs)
        cma_boundary.boundary.plot(ax=ax, 
                          edgecolor='black')
        plt.tight_layout()
        plt_fname = 'data/output/lq-graphs/ct-year-maps/location_quotient_ct_' + cohort + "_in_" + col + ".png"
        plt.savefig(plt_fname)
        plt.close()
    # plt_title = 
    # plt.show()
# # Step 2: Get whole CMA counts for each cohort in each year
# cma_yearly_cohort_pop_totals = {
#     1981 : {}, 
#     1986 : {}, 
#     1991 : {}, 
#     1996 : {}, 
#     2001 : {}, 
#     2006 : {}, 
#     2011 : {}, 
#     2016 : {}, 
#     2021 : {} 
# }

# # Create dataframes to hold proportions
# adjusted_ct_proportions_of_cohorts = {
#     1981 : pd.DataFrame(), 
#     1986 : pd.DataFrame(), 
#     1991 : pd.DataFrame(), 
#     1996 : pd.DataFrame(), 
#     2001 : pd.DataFrame(), 
#     2006 : pd.DataFrame(), 
#     2011 : pd.DataFrame(), 
#     2016 : pd.DataFrame(), 
#     2021 : pd.DataFrame()
# }

# cohort_counts = {}
# cohort_proportions = {}
# # Calculate cohort population totals
# for cohort in cma_yearly_cohort_pop_totals:
#     ages_dict, cohort_dict = cohort_helpers.get_age_and_cohort_dictionaries(cohort)
#     for cohort in cohort_dict.keys():
#         colname = "c_" + cohort + "_in_" + str(cohort)
#         if(colname in adjusted_ct_data[cohort].columns.to_list()):
#             cma_yearly_cohort_pop_totals[cohort][cohort] = adjusted_ct_data[cohort][colname].sum()
#             adjusted_ct_proportions_of_cohorts[cohort][colname] = adjusted_ct_data [cohort][colname] / adjusted_ct_data[cohort][colname].sum()
#             if (cohort not in cohort_counts.keys()):
#                 cohort_counts[cohort] = pd.DataFrame()
#                 cohort_proportions[cohort] = pd.DataFrame()
#             cohort_counts[cohort] = pd.merge(cohort_counts[cohort], 
#                                              adjusted_ct_data[cohort][colname], 
#                                              how='outer', 
#                                              left_index=True,
#                                              right_index=True)
#             cohort_proportions[cohort] = pd.merge(cohort_proportions[cohort], 
#                                                   adjusted_ct_proportions_of_cohorts[cohort][colname],
#                                                   how='outer',
#                                                   left_index=True,
#                                                   right_index=True)

# for cohort in cohort_counts:
#     fname = 'data/output/adjusted-ct-counts-by-cohort/' + cohort + '.csv'
#     cohort_counts[cohort].to_csv(fname)


# for cohort in adjusted_ct_proportions_of_cohorts:
#     fname = 'data/output/adjusted-ct-cohort-proportions/' + str(cohort) + ".csv"
#     adjusted_ct_proportions_of_cohorts[cohort].to_csv(fname)



# flipped_counts = {}
# flipped_proportions = {}
# for cohort in cohort_counts:
#     flipped_counts[cohort] = cohort_counts[cohort].transpose()
#     flipped_proportions[cohort] = cohort_proportions[cohort].transpose()

#     flipped_counts[cohort] = flipped_counts[cohort].set_index(flipped_counts[cohort].index.str[-4:])
#     flipped_proportions[cohort] = flipped_proportions[cohort].set_index(flipped_proportions[cohort].index.str[-4:])

#     count_fname = 'data/output/cohort-counts/cohort_counts_' + cohort + '.csv'
#     proportions_fname = 'data/output/cohort-proportions/cohort_proportions_' + cohort + '.csv'

#     flipped_counts[cohort].to_csv(count_fname)
#     flipped_proportions[cohort].to_csv(proportions_fname)