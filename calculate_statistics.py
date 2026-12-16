import pandas as pd
import numpy as np
import helpers.cohorts as cohorts
import numpy as np
import helpers.filenames as filenames

QUANTILE = 4

# Step 1: Read adjusted cohort counts by census tract into a collector table
def calculate_characteristic_rates(year, geo="census_tract"):
    counts = pd.read_csv(filenames.get_census_tract_characteristic_adjusted_counts_fname(year),
                         dtype={'ctuid_2021' : 'str'})
    # read area for population density
    census_tract_areas_2021 = pd.read_csv(filenames.get_census_tract_geo_lookup_table_fname('area_km'),
                                       dtype={'ctuid_2021' : 'str'})
    counts = pd.merge(left=counts,
                      right=census_tract_areas_2021,
                      on='ctuid_2021',
                      how='left')
    
    counts = counts.set_index('ctuid_2021')

    if not geo == 'census_tract':
        geo_lookup_table = pd.read_csv(filenames.get_census_tract_geo_lookup_table_fname(geo),
                                       dtype={'ctuid_2021' : 'str'})
        geo_lookup_table.set_index('ctuid_2021')
        counts = pd.merge(left=counts,
                          right=geo_lookup_table,
                          left_index=True,
                          right_index=True)
        counts['ctuid_2021'] = counts.index
        counts = counts.set_index(['ctuid_2021','geo_name', 'geo_title'])
        counts = counts.groupby(level=['geo_name', 'geo_title']).sum()

    for col in counts.columns:
        counts[col] = pd.to_numeric(counts[col], errors='coerce')
    rates = counts[[]]
    if 'commute_total' in counts.columns:
        rates['commute_non_auto'] = counts[['commute_transit', 'commute_walk', 'commute_bicycle', 'commute_other']].sum(axis=1) / counts['commute_total']
        rates['commute_walk'] = counts['commute_walk'] / counts['commute_total']
    rates['recent_migrants_outside_canada'] = counts['mobility_status_outside_canada'] / counts['pop_total']
    rates['non_movers'] = counts['mobility_status_non_movers'] / counts['pop_total']
    rates['single_detached'] = counts['dwell_structure_single_detached'] / counts['dwell_total']
    rates['non_family_hhlds'] = counts['hhld_families_non_family'] / counts['hhld_total']
    rates['rental'] = counts['dwell_tenure_tenant'] / counts['dwell_total']
    if 'dwell_bedrooms_0_to_1' in counts.columns:
        rates['dwell_bedrooms_0_to_1'] = counts['dwell_bedrooms_0_to_1'] / counts['dwell_total']

    # Calculate population density

    rates['pop_density_per_km'] = counts['pop_total'] / counts['area_km']
    rates['dwell_density_per_km'] = counts['dwell_total'] / counts['area_km']
    
    rates.to_csv(filenames.get_census_tract_characteristic_adjusted_rates_fname(year, geo))
    return rates

def calculate_in_year_quantiles(rates, year):
    in_year_quantiles = rates[[]]
    for col in rates:
        in_year_quantiles[col] = pd.qcut(rates[col], QUANTILE, labels=False, duplicates='drop')
    in_year_quantiles.to_csv(filenames.get_census_tract_characteristic_adjusted_in_year_quantiles_fname(year))
    return in_year_quantiles

def apply_reference_quantiles(rates, year, reference_year=2021):
    reference_rates = calculate_characteristic_rates(reference_year)
    quantiles = rates[[]]
    quantile_labels = ['census_tract_quantile_' + str(x) for x in range(QUANTILE)]
    for col in rates:
        labels, reference_bins = pd.qcut(reference_rates[col], QUANTILE, retbins=True)
        reference_bins_fname = filenames.get_quantile_reference_bins_fname(col, reference_year)
        print("Saving reference bins for", col, "quantiles to", reference_bins_fname)
        reference_bins = np.round(reference_bins,decimals=4)
        np.savetxt(reference_bins_fname, reference_bins, delimiter=",", fmt='%1.4f')
        quantiles[col] = pd.cut(rates[col], reference_bins, labels=quantile_labels)
    quantiles.to_csv(filenames.get_census_tract_characteristic_adjusted_relative_quantiles_fname(year))
    return quantiles

def create_characteristic_lookup_tables():
    colnames = ['ctuid_2021', 'census_year'] + list(filenames.characteristic_titles.keys())
    all_quantiles_collector = pd.DataFrame(columns=colnames)
    all_rates_collector = pd.DataFrame(columns=colnames)
    for year in cohorts.get_years_range():
        rates = calculate_characteristic_rates(year)
        calculate_characteristic_rates(year, 'census_division')
        calculate_in_year_quantiles(rates, year)
        quantiles = apply_reference_quantiles(rates, year, reference_year=2021)
        quantiles['ctuid_2021'] = quantiles.index
        quantiles['census_year'] = year
        rates['ctuid_2021'] = quantiles.index
        rates['census_year'] = year
        all_quantiles_collector = pd.concat([all_quantiles_collector, quantiles.reset_index(drop=True)], axis=0)
        all_rates_collector = pd.concat([all_rates_collector, rates.reset_index(drop=True)], axis=0)

    all_quantiles_collector.to_csv(filenames.get_all_characteristic_quantiles_fname())
    all_rates_collector.to_csv(filenames.get_all_characteristic_rates_fname())

    all_quantiles_collector = all_quantiles_collector.set_index(['ctuid_2021', 'census_year'])
    for col in all_quantiles_collector.columns:
        fname = filenames.get_census_tract_geo_lookup_table_fname(col)
        lookup_series = all_quantiles_collector[col]
        lookup_series = lookup_series.rename('geo_name')
        lookup_name = lookup_series.rename('geo_title')
        lookup_table = pd.concat([lookup_series, lookup_name],axis=1) # same values for now
        lookup_table.to_csv(fname)

create_characteristic_lookup_tables()

# population counts
def concatenate_all_data():
    all_data = pd.DataFrame(columns=['census_year', 'cohort', 'ctuid_2021', 'statistic'])   # collector table
    for year in cohorts.get_years_range():
        adjusted_ct_data_fname = filenames.get_cohort_by_census_tract_adjusted_counts_fname(year)
        print("Reading adjusted census tract data from", adjusted_ct_data_fname)
        adjusted_ct_data = pd.read_csv(adjusted_ct_data_fname, dtype={'ctuid_2021' : 'str'})

        ages_cohort_dict, cohort_ages_dict = cohorts.get_age_and_cohort_dictionaries(year)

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

    all_data_fname = filenames.get_all_counts_data_fname()
    print("Saving all data to", all_data_fname)
    all_data.to_csv(all_data_fname)
    return all_data

def calculate_statistics(all_data, geo_name):
    print("Calculating statistics")
    geo_label = ''
    if geo_name in filenames.geo_titles.keys():
        geo_label = filenames.geo_titles[geo_name]
    else:
        geo_label = geo_name
    if(geo_name == 'census_tract'):
        all_data = all_data.rename({'ctuid_2021' : 'geo_name'}, axis=1)
        all_data['geo_title'] = all_data['geo_name']
        all_data = all_data.set_index(['census_year', 'cohort', 'geo_name', 'geo_title'])
    else:
        geo_lookup_table = pd.read_csv(filenames.get_census_tract_geo_lookup_table_fname(geo_name),
                                       dtype={'ctuid_2021' : 'str'})
        if 'census_year' in geo_lookup_table.columns:
            all_data = pd.merge(left=all_data,
                                right=geo_lookup_table,
                                on=['ctuid_2021', 'census_year'])
        else:
            all_data = pd.merge(left=all_data,
                                right=geo_lookup_table,
                                on='ctuid_2021')
        all_data = all_data.set_index(['census_year', 'cohort', 'ctuid_2021', 'geo_name', 'geo_title'])
        all_data = all_data.groupby(level=['census_year', 'cohort', 'geo_name', 'geo_title']).sum()


    people_in_local_geo = all_data.loc[all_data.index.get_level_values('cohort') == 'all_cohorts'].droplevel('cohort')
    people_in_local_geo.to_csv(filenames.get_total_pop_counts_fname(geo_label))
    people_in_cma = people_in_local_geo.groupby(level=['census_year']).sum()

    all_data = all_data.drop("all_cohorts", level='cohort', axis=0)

    counts_fname = filenames.get_stat_fname('Count', geo_name)
    print("Saving counts to", counts_fname)
    all_data.to_csv(counts_fname)

    print("Calculating local proportions")
    local_proportions = all_data / people_in_local_geo.replace(0,np.nan)
    local_proportions_fname = filenames.get_stat_fname('Local Proportion', geo_name)
    print("Saving local proportions to", local_proportions_fname)
    local_proportions.to_csv(local_proportions_fname)

    print("Calculating location quotients")
    cohort_in_cma = all_data.groupby(level=['census_year', 'cohort']).sum()
    location_quotients = local_proportions / cohort_in_cma * people_in_cma
    location_quotients_fname = filenames.get_stat_fname('Location Quotient', geo_name) 
    print("Saving location quotients to", location_quotients_fname)
    location_quotients.to_csv(location_quotients_fname)

    print("Calculating proportions of cohort")
    cohort_proportions = all_data / cohort_in_cma

    proportions_fname = filenames.get_stat_fname('Cohort Proportion', geo_name)
    print("Saving cohort proportions to", proportions_fname)
    cohort_proportions.to_csv(proportions_fname)

all_data = concatenate_all_data()
for geo_name in filenames.geo_titles:
    if geo_name != 'census_metropolitan_area':
        calculate_statistics(all_data, geo_name)

for characteristic in filenames.characteristic_titles:
    calculate_statistics(all_data, characteristic)

