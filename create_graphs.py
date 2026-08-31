import pandas as pd
import geopandas as gpd
# import numpy as np
import cohort_helpers
import filename_helpers
import matplotlib.pyplot as plt
import numpy as np
import matplotlib.animation as animation
import folium
import branca.colormap as cm

def create_line_graph(all_data, stat_type, geo_label,  cohort):
    print("Selecting data for", cohort, "cohort")
    cohort_data = all_data[all_data.index.get_level_values('cohort') == cohort]
    cohort_data.index = cohort_data.index.droplevel('cohort')
    ct_cols_df = cohort_data.unstack('geo_name')

    plt_title = stat_type + ' of ' + cohort + " Cohort by " + geo_label
    print("Creating line plot for", plt_title)
    x_labels = [str(year) + " (" + cohort_helpers.get_age_and_cohort_dictionaries(year)[1][cohort] + ")" for year in ct_cols_df.index]
    ct_cols_df.plot(legend=False)
    plt.xticks(ticks=(ct_cols_df.index), labels=x_labels, rotation=90)
    plt_title = stat_type + ' of ' + cohort + " by " + geo_label
    plt.title(plt_title)
    plt.xlabel('Census Year (Cohort\'s Age)')
    plt.ylabel(stat_type)
    plt.tight_layout()
    plt_fname = filename_helpers.get_graph_fname(stat_type, geo_label, 'line', cohort)
    print("Saving line graph to", plt_fname)
    plt.savefig(plt_fname)
    plt.close()

def create_area_graph(all_data, stat_type, geo_label,  cohort):
    print("Selecting data for", cohort, "cohort")
    cohort_data = all_data[all_data.index.get_level_values('cohort') == cohort]
    cohort_data.index = cohort_data.index.droplevel('cohort')
    ct_cols_df = cohort_data.unstack('geo_name')

    plt_title = stat_type + ' of ' + cohort + " Cohort by " + geo_label
    print("Creating area plot for", plt_title)
    x_labels = [str(year) + " (" + cohort_helpers.get_age_and_cohort_dictionaries(year)[1][cohort] + ")" for year in ct_cols_df.index]
    ct_cols_df.plot.area(legend=False)
    plt.xticks(ticks=(ct_cols_df.index), labels=x_labels, rotation=90)
    plt_title = stat_type + ' of ' + cohort + " by " + geo_label
    plt.title(plt_title)
    plt.xlabel('Census Year (Cohort\'s Age)')
    plt.ylabel(stat_type)
    plt.tight_layout()
    plt_fname = filename_helpers.get_graph_fname(stat_type, geo_label, 'area', cohort)
    print("Saving area graph to", plt_fname)
    plt.savefig(plt_fname)
    plt.close()

def create_all_graphs():
    location_quotients_fname = filename_helpers.get_stat_fname('Location Quotient', 'Census Tract')
    location_quotients = pd.read_csv(location_quotients_fname)
    location_quotients = location_quotients.set_index(['census_year','cohort','geo_name'])

    for cohort in location_quotients.index.get_level_values('cohort').unique():
        create_line_graph(all_data=location_quotients,
                        stat_type='Location Quotient',
                        geo_label = 'Census Tract',
                        cohort=cohort)
        
    proportions_fname = filename_helpers.get_stat_fname('Proportion', 'Census Tract')
    proportions = pd.read_csv(proportions_fname)
    proportions = proportions.set_index(['census_year','cohort','geo_name'])

    for cohort in proportions.index.get_level_values('cohort').unique():
        create_line_graph(all_data=proportions,
                        stat_type='Proportion',
                        geo_label = 'Census Tract',
                        cohort=cohort)
        create_area_graph(all_data=proportions,
                        stat_type='Proportion',
                        geo_label = 'Census Tract',
                        cohort=cohort)