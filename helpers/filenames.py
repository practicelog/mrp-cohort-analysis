import os

def get_2016_census_profile_fname():
    return 'data/2016-census-profile/98-401-X2016043_eng_CSV/98-401-X2016043_English_CSV_data.csv'

geography_fnames = {
    'census_division' : 'lcd_000a21a_e',     # census division
    'census_metropolitan_area' : 'lcma000a21a_e',   # census metropolitan area
    'census_subdivision' : 'lcsd000a21a_e',   # census subdivision
    'census_tract' : 'lct_000a21a_e',     # census tract
    'federal_electoral_district' : 'lfed000a21a_e',   # federal electoral district !! Not working !!
}

geo_prefixes = {
    'census_division' : 'cd',     # census division
    'census_metropolitan_area' : 'cma',   # census metropolitan area
    'census_subdivision' : 'csd',   # census subdivision
    'census_tract' : 'ct',     # census tract
    'federal_electoral_district' : 'fed',   # federal electoral district !! Not working !!
}

geo_titles = {
    'census_division' : 'Census Division',     # census division
    'census_metropolitan_area' : 'Census Metropolitan Area',   # census metropolitan area
    'census_subdivision' : 'Census Subdivision',   # census subdivision
    'census_tract' : 'Census Tract',     # census tract
    'federal_electoral_district' : 'Federal Electoral District',   # federal electoral district !! Not working !!
    # 'church_wellesley' : 'Church-Wellesley',
    # 'toronto' : 'City of Toronto'
}

characteristic_titles = {
    'commute_non_auto' : 'Non-Auto Commute',
    'commute_walk' : 'Walking Commute',
    'recent_migrants_outside_canada' : 'Moved from Outside Canada (5 years)',
    'non_movers' : 'Did Not Move (5 years)',
    'single_detached' : 'Single-Detached Housing',
    'non_family_hhlds' : 'Non- Census-Family Households',
    'rental' : 'Rental Dwellings',
    'dwell_bedrooms_0_to_1' : 'Studio and One Bedroom Dwellings',
    'pop_density_per_km' : 'Population Density per sq-km',
    'dwell_density_per_km' : 'Dwelling Density per sq-km'
}

def get_shp_filename(geo):
    return 'data/boundaries/' + geography_fnames[geo] + '/' + geography_fnames[geo] + '.shp'

def check_and_make_folders_for(folder, filename):
    if not os.path.isdir(folder):
            os.makedirs(folder)
    return folder + filename

def get_geo_reference_map_fname(geo):
    return check_and_make_folders_for('data/output/reference_maps/',  geo + '_census_tract_reference_map.png')

def get_census_tract_geo_lookup_table_fname(geo):
    return check_and_make_folders_for('./data/output/statistics/' + geo + '/', 'census_tract_' + geo + "_lookup_table.csv")

def get_age_by_census_tract_raw_fname(year):
    return check_and_make_folders_for("./data/age_by_census_tract_raw/", str(year) + ".csv")

def get_cohort_by_census_tract_unadjusted_counts_fname(year):
    return check_and_make_folders_for('./data/output/cohort_by_census_tract_unadjusted/' , str(year) + ".csv")

def get_crosswalk_fname(year):
    return check_and_make_folders_for("./data/crosswalk_tables/", "ct_" + str(year) + "_2021.csv")

def get_cohort_by_census_tract_adjusted_counts_fname(year):
    return check_and_make_folders_for('./data/output/cohort_by_census_tract_adjusted/', str(year) + '.csv')

def get_merge_results_plot_fname():
    return check_and_make_folders_for('./data/output/cohort_by_census_tract_adjusted/','merge_results.png')

def get_merge_errors_data_fname():
    return check_and_make_folders_for('./data/output/cohort_by_census_tract_adjusted/','merge_errors.csv')

def get_merge_errors_map_fname():
    return check_and_make_folders_for('./data/output/cohort_by_census_tract_adjusted/','merge_errors.html')

def get_all_counts_data_fname():
    return check_and_make_folders_for('./data/output/','all_adjusted_cohort_counts_ct.csv')

def get_stat_fname(stat_type, geo_name):
    if geo_name in geo_titles:
        geo_label = geo_titles[geo_name]
    else:
        geo_label = geo_name
    return check_and_make_folders_for('./data/output/statistics/' + geo_label.lower().replace(' ', '_') + "/", 
                            geo_label.lower().replace(" ", '_') + "_" + stat_type.lower().replace(' ', '_') + ".csv" )

def get_quantile_reference_bins_fname(geo_name, year=2021):
    if geo_name in geo_titles:
        geo_label = geo_titles[geo_name]
    else:
        geo_label = geo_name
    return check_and_make_folders_for('./data/output/statistics/' + geo_label.lower().replace(' ', '_') + "/", 
                                geo_label.lower().replace(" ", '_') + "_reference_quantile_bins_" + str(year) + ".csv" )

def get_census_tract_characteristics_raw_data_fname(year):
    return "./data/ct_characteristics_raw/Census Characteristics Formatting - " + str(year) + ".csv"

def get_census_tract_characteristic_adjusted_counts_fname(year):
    return check_and_make_folders_for('./data/output/ct_characteristics/', 'ct_characteristic_counts_' + str(year) +".csv")

def get_census_tract_characteristic_adjusted_rates_fname(year, geo):
    return check_and_make_folders_for('./data/output/ct_characteristics/', 'ct_characteristic_rates_' + geo + "_" + str(year) +".csv")

def get_census_tract_characteristic_adjusted_in_year_quantiles_fname(year):
    return check_and_make_folders_for('./data/output/ct_characteristics/', 'ct_characteristic_in_year_quantiles_' + str(year) + '.csv')

def get_census_tract_characteristic_adjusted_relative_quantiles_fname(year):
    return check_and_make_folders_for('./data/output/ct_characteristics/', 'ct_characteristic_relative_quantiles_' + str(year) + '.csv')

def get_all_characteristic_quantiles_fname():
    return check_and_make_folders_for('./data/output/','all_relative_quantiles_census_tract_characteristics.csv')

def get_all_characteristic_rates_fname():
    return check_and_make_folders_for('./data/output/','all_rates_census_tract_characteristics.csv')

def get_total_pop_counts_fname(geo):
    return check_and_make_folders_for('./data/output/statistics/' + geo.lower().replace(" ", '_') + '/',  
                                      geo.lower().replace(" ", '_') + '_total_pop_counts_' + ".csv")