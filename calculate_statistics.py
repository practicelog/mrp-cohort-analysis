import pandas as pd
import geopandas as gpd
# import numpy as np
import cohort_helpers
import matplotlib.pyplot as plt
import numpy as np
import matplotlib.animation as animation
import folium
import branca.colormap as cm
import filename_helpers

QUANTILE = 4
# TODO: check that it's dividing by the total pop for the ct in the census, not just the age groups present in the table

# Step 1: Read adjusted cohort counts by census tract into a collector table
def calculate_ct_characteristic_rates(year):
    counts = pd.read_csv(filename_helpers.get_ct_characteristic_adjusted_counts_fname(year),
                         dtype={'ctuid_2021' : 'str'})
    counts = counts.set_index('ctuid_2021')
    rates = counts[[]]
    rates['commute_non_auto'] = counts[['commute_transit', 'commute_walk', 'commute_bicycle', 'commute_other']].sum(axis=1) / counts['commute_total']
    rates['commute_walk'] = counts['commute_walk'] / counts['commute_total']
    rates['recent_migrants_outside_canada'] = counts['mobility_status_outside_canada'] / counts['pop_total']
    rates['non_movers'] = counts['mobility_status_non_movers'] / counts['pop_total']
    rates['single_detached'] = counts['dwell_structure_single_detached'] / counts['dwell_total']
    rates['non_family_hhlds'] = counts['hhld_families_non_family']
    rates['rental'] = counts['dwell_tenure_tenant'] / counts['dwell_total']
    rates.to_csv(filename_helpers.get_ct_characteristic_adjusted_rates_fname(year))
    return rates

def calculate_in_year_quantiles(rates, year):
    in_year_quantiles = rates[[]]
    for col in rates:
        in_year_quantiles[col] = pd.qcut(rates[col], QUANTILE, labels=False)
    in_year_quantiles.to_csv(filename_helpers.get_ct_characteristic_adjusted_in_year_quantiles_fname(year))
    return in_year_quantiles

def apply_reference_quantiles(rates, year, reference_year=2021):
    reference_rates = calculate_ct_characteristic_rates(reference_year)
    quantiles = rates[[]]
    for col in reference_rates:
        labels, reference_bins = pd.qcut(reference_rates, QUANTILE, retbins=True)
        quantiles[col] = pd.cut(rates[col], reference_bins)
    print(quantiles)
    quantiles.to_csv(filename_helpers.get_ct_characteristic_adjusted_relative_quantiles_fname(year))

rates_2016 = calculate_ct_characteristic_rates(2016)
apply_reference_quantiles(rates_2016, 2016)

def concatenate_all_data():
    all_data = pd.DataFrame(columns=['census_year', 'cohort', 'ctuid_2021', 'statistic'])   # collector table

    for year in cohort_helpers.get_years_range():
        adjusted_ct_data_fname = filename_helpers.get_cohort_by_ct_adjusted_counts_fname(year)
        print("Reading adjusted census tract data from", adjusted_ct_data_fname)
        adjusted_ct_data = pd.read_csv(adjusted_ct_data_fname, dtype={'ctuid_2021' : 'str'})

        ages_cohort_dict, cohort_ages_dict = cohort_helpers.get_age_and_cohort_dictionaries(year)

        for cohort in cohort_ages_dict.keys():
            cohort_colname = "c_" + cohort + "_in_" + str(year)
            if cohort_colname in adjusted_ct_data.columns:
                print("Adding data for", cohort, "in", year, "at age", cohort_ages_dict[cohort], "to collector table")  
                cohort_counts = adjusted_ct_data[['ctuid_2021', cohort_colname]]
                cohort_counts = cohort_counts.rename({cohort_colname : 'statistic'}, axis=1)
                cohort_counts['census_year'] = year
                cohort_counts['cohort'] = cohort
                all_data = pd.concat([all_data, cohort_counts])
            else:
                print("Cohort", cohort, "not found in census year", year, "at age", cohort_ages_dict[cohort])

        print("Adding total population count for", year)
        pop_total_counts = adjusted_ct_data[['ctuid_2021', 'pop_total']]
        pop_total_counts = pop_total_counts.rename({'pop_total' : 'statistic'}, axis=1)
        pop_total_counts['census_year'] = year
        pop_total_counts['cohort'] = 'all_cohorts'
        all_data = pd.concat([all_data, pop_total_counts])

    all_data_fname = filename_helpers.get_all_counts_data_fname()
    print("Saving all data to", all_data_fname)
    all_data.to_csv(all_data_fname)
    return all_data

def calculate_statistics(all_data, geo_name):
    print("Calculating statistics")
    if(geo_name == 'ct'):
        all_data = all_data.rename({'ctuid_2021' : 'geo_name'}, axis=1)
        all_data['geo_title'] = all_data['geo_name']
        all_data = all_data.set_index(['census_year', 'cohort', 'geo_name', 'geo_title'])
    else:
        geo_lookup_table = pd.read_csv(filename_helpers.get_ct_geo_lookup_table_fname(geo_name),
                                       dtype={'ctuid_2021' : 'str'})
        all_data = pd.merge(left=all_data,
                            right=geo_lookup_table,
                            on='ctuid_2021')
        all_data = all_data.set_index(['census_year', 'cohort', 'ctuid_2021', 'geo_name', 'geo_title'])
        all_data = all_data.groupby(level=['census_year', 'cohort', 'geo_name', 'geo_title']).sum()


    people_in_local_geo = all_data.loc[all_data.index.get_level_values('cohort') == 'all_cohorts'].droplevel('cohort')
    people_in_cma = people_in_local_geo.groupby(level=['census_year']).sum()

    all_data = all_data.drop("all_cohorts", level='cohort', axis=0)

    counts_fname = filename_helpers.get_stat_fname('Count', geo_name)
    print("Saving counts to", counts_fname)
    all_data.to_csv(counts_fname)

    print("Calculating local proportions")
    local_proportions = all_data / people_in_local_geo.replace(0,np.nan)
    local_proportions_fname = filename_helpers.get_stat_fname('Local Proportion', geo_name)
    print("Saving local proportions to", local_proportions_fname)
    local_proportions.to_csv(local_proportions_fname)

    print("Calculating location quotients")
    cohort_in_cma = all_data.groupby(level=['census_year', 'cohort']).sum()
    location_quotients = local_proportions / cohort_in_cma * people_in_cma
    location_quotients_fname = filename_helpers.get_stat_fname('Location Quotient', geo_name) 
    print("Saving location quotients to", location_quotients_fname)
    location_quotients.to_csv(location_quotients_fname)

    print("Calculating proportions of cohort")
    proportions = all_data / cohort_in_cma

    proportions_fname = filename_helpers.get_stat_fname('Proportion', geo_name)
    print("Saving proportions to", proportions_fname)
    proportions.to_csv(proportions_fname)
