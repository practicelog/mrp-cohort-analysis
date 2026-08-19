boundaries_folder = './data/boundaries/'
geography_fnames = {
    'cd' : 'lcd_000a21a_e',     # census division
    'cma' : 'lcma000a21a_e',   # census metropolitan area
    'csd' : 'lcsd000a21a_e',   # census subdivision
    'ct' : 'lct_000a21a_e',     # census tract
    'fed' : 'lfed000a21a_e',   # federal electoral district !! Not working !!
}

def get_shp_filename(geo):
    return boundaries_folder + geography_fnames[geo] + '/' + geography_fnames[geo] + '.shp'

def get_geo_reference_map_fname(geo):
    return boundaries_folder + geo + '_ct_ref.png'

def get_ct_geo_lookup_table_fname(geo):
    return './data/ct-lookup-tables/ct_' + geo + "_lookup_table.csv"

def get_age_by_ct_raw_fname(year):
    return "./data/age-by-ct/" + str(year) + ".csv"

def get_cohort_by_ct_unadjusted_counts_fname(year):
    return './data/output/cohort-by-ct-unadjusted/' + str(year) + ".csv"

def get_crosswalk_fname(year):
    return "./data/crosswalk-tables/ct_" + str(year) + "_2021.csv"

def get_cohort_by_ct_adjusted_counts_fname(year):
    return './data/output/cohort-by-ct-adjusted/' + str(year) + '.csv'

def get_all_counts_data_fname():
    return 'data/output/all_adjusted_cohort_counts_ct.csv'

def get_stat_fname(stat_type, geo_label):
    return 'data/output/' + stat_type.lower().replace(' ', '-') + "/" + stat_type.lower().replace(' ', '_') + "_" + geo_label.lower().replace(" ", '_') + ".csv"

def get_graph_fname(stat_type, geo_label, plot_type, cohort):
    return 'data/output/' + stat_type.lower().replace(' ', '-') + "/" + geo_label.lower().replace(" ", '-') + "/" + stat_type.lower().replace(' ', '_') + "_" + cohort + "_" + plot_type + ".png"