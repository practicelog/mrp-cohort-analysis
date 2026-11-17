import os

def get_2016_census_profile_fname():
    return 'data/2016-census-profile/98-401-X2016043_eng_CSV/98-401-X2016043_English_CSV_data.csv'

boundaries_folder = './data/boundaries/'
geography_fnames = {
    'cd' : 'lcd_000a21a_e',     # census division
    'cma' : 'lcma000a21a_e',   # census metropolitan area
    'csd' : 'lcsd000a21a_e',   # census subdivision
    'ct' : 'lct_000a21a_e',     # census tract
    'fed' : 'lfed000a21a_e',   # federal electoral district !! Not working !!
}

geo_titles = {
    'cd' : 'Census Division',     # census division
    'cma' : 'Census Metropolitan Area',   # census metropolitan area
    'csd' : 'Census Subdivision',   # census subdivision
    'ct' : 'Census Tract',     # census tract
    'fed' : 'Federal Electoral District',   # federal electoral district !! Not working !!
    # 'church_wellesley' : 'Church-Wellesley',
    # 'toronto' : 'City of Toronto'
}

characteristic_colnames = {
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
    return boundaries_folder + geography_fnames[geo] + '/' + geography_fnames[geo] + '.shp'

def check_and_make_folders_for(folder, filename):
    if not os.path.isdir(folder):
            os.makedirs(folder)
    return folder + filename

def get_geo_reference_map_fname(geo):
    return boundaries_folder + geo + '_ct_ref.png'

def get_ct_geo_lookup_table_fname(geo):
    return check_and_make_folders_for('./data/output/ct_lookup_tables/', 'ct_' + geo + "_lookup_table.csv")

def get_age_by_ct_raw_fname(year):
    return check_and_make_folders_for("./data/age_by_ct_raw/", str(year) + ".csv")

def get_cohort_by_ct_unadjusted_counts_fname(year):
    return check_and_make_folders_for('./data/output/cohort_by_ct_unadjusted/' , str(year) + ".csv")

def get_crosswalk_fname(year):
    return check_and_make_folders_for("./data/crosswalk_tables/", "ct_" + str(year) + "_2021.csv")

def get_cohort_by_ct_adjusted_counts_fname(year):
    return check_and_make_folders_for('./data/output/cohort_by_ct_adjusted/', str(year) + '.csv')

def get_merge_results_plot_fname():
    return check_and_make_folders_for('./data/output/cohort_by_ct_adjusted/','merge_results.png')

def get_merge_errors_data_fname():
    return check_and_make_folders_for('./data/output/cohort_by_ct_adjusted/','merge_errors.csv')

def get_merge_errors_map_fname():
    return check_and_make_folders_for('./data/output/cohort_by_ct_adjusted/','merge_errors.html')

def get_all_counts_data_fname():
    return check_and_make_folders_for('./data/output/','all_adjusted_cohort_counts_ct.csv')

def get_stat_fname(stat_type, geo_name):
    if geo_name in geo_titles:
        geo_label = geo_titles[geo_name]
    else:
        geo_label = geo_name
    return check_and_make_folders_for('./data/output/' + geo_label.lower().replace(' ', '_') + "/", 
                            geo_label.lower().replace(" ", '_') + "_" + stat_type.lower().replace(' ', '_') + ".csv" )
def get_quantile_reference_bins_fname(geo_name, year=2021):
    if geo_name in geo_titles:
        geo_label = geo_titles[geo_name]
    else:
        geo_label = geo_name
    return check_and_make_folders_for('./data/output/' + geo_label.lower().replace(' ', '_') + "/", 
                                geo_label.lower().replace(" ", '_') + "_reference_quantile_bins_" + str(year) + ".csv" )

def get_graph_fname(stat_type, geo_label, plot_type, cohort):
    return check_and_make_folders_for('./data/output/' + geo_label.lower().replace(" ", '_') + "/" + stat_type.lower().replace(' ', '_')  + "/graphs/",
                            stat_type.lower().replace(' ', '_') + "_" + plot_type + "_" + cohort + ".png")

def get_flat_map_fname(stat_type, geo_label, cohort, year):
    return check_and_make_folders_for('./data/output/' + geo_label.lower().replace(" ", '_') + "/" + stat_type.lower().replace(' ', '_')  + "/maps/",
                                      stat_type.lower().replace(' ', '_') + "_" + cohort + "_in_" + str(year) + ".png")

def get_folium_map_fname(stat_type, geo_label, cohort):
    return check_and_make_folders_for('./data/output/' + geo_label.lower().replace(" ", '_') + "/" + stat_type.lower().replace(' ', '_')  + "/folium/",
                                      stat_type.lower().replace(' ', '_') + "_" + cohort + ".html")

def get_ct_characteristics_raw_data_fname(year):
    return "./data/uoft-census-analyzer-raw/ct-characteristics/Census Characteristics Formatting - " + str(year) + ".csv"

def get_ct_characteristic_adjusted_counts_fname(year):
    return check_and_make_folders_for('./data/output/ct_characteristics/', 'ct_characteristic_counts_' + str(year) +".csv")

def get_ct_characteristic_adjusted_rates_fname(year, geo):
    return check_and_make_folders_for('./data/output/ct_characteristics/', 'ct_characteristic_rates_' + geo + "_" + str(year) +".csv")

def get_ct_characteristic_adjusted_in_year_quantiles_fname(year):
    return check_and_make_folders_for('./data/output/ct_characteristics/', 'ct_characteristic_in_year_quantiles_' + str(year) + '.csv')

def get_ct_characteristic_adjusted_relative_quantiles_fname(year):
    return check_and_make_folders_for('./data/output/ct_characteristics/', 'ct_characteristic_relative_quantiles_' + str(year) + '.csv')

def get_all_characteristic_quantiles_fname():
    return check_and_make_folders_for('./data/output/','all_relative_quantiles_ct_characteristics.csv')

def get_all_characteristic_rates_fname():
    return check_and_make_folders_for('./data/output/','all_rates_ct_characteristics.csv')

def get_total_pop_counts_fname(geo):
    return check_and_make_folders_for('./data/output/' + geo.lower().replace(" ", '_') + '/',  
                                      geo.lower().replace(" ", '_') + '_total_pop_counts_' + ".csv")