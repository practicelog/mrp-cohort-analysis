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

# def create_line_graph(all_data, stat_type, geo_name,  cohort):
#     geo_label = filename_helpers.geo_titles[geo_name]
#     make_legend = geo_name in ['cd', 'csd']
    
#     print("Selecting data for", cohort, "cohort")
#     cohort_data = all_data[all_data.index.get_level_values('cohort') == cohort]
#     cohort_data.index = cohort_data.index.droplevel('cohort')
#     ct_cols_df = cohort_data.unstack('geo_name')

#     plt_title = stat_type + ' of ' + cohort + " Cohort by " + geo_label
#     print("Creating line plot for", plt_title)
#     x_labels = [str(year) + " (" + cohort_helpers.get_age_and_cohort_dictionaries(year)[1][cohort] + ")" for year in ct_cols_df.index]
#     ct_cols_df.plot(legend=make_legend)
#     plt.xticks(ticks=(ct_cols_df.index), labels=x_labels, rotation=90)
#     plt_title = stat_type + ' of ' + cohort + " by " + geo_label
#     plt.title(plt_title)
#     plt.xlabel('Census Year (Cohort\'s Age)')
#     plt.ylabel(stat_type)
#     plt.tight_layout()
#     plt_fname = filename_helpers.get_graph_fname(stat_type, geo_label, 'line', cohort)
#     print("Saving line graph to", plt_fname)
#     plt.savefig(plt_fname)
#     plt.close()

# def create_area_graph(all_data, stat_type, geo_name,  cohort):
#     geo_label = filename_helpers.geo_titles[geo_name]
#     print("Selecting data for", cohort, "cohort")
#     cohort_data = all_data[all_data.index.get_level_values('cohort') == cohort]
#     cohort_data.index = cohort_data.index.droplevel('cohort')
#     ct_cols_df = cohort_data.unstack('geo_name')

#     plt_title = stat_type + ' of ' + cohort + " Cohort by " + geo_label
#     print("Creating area plot for", plt_title)
#     x_labels = [str(year) + " (" + cohort_helpers.get_age_and_cohort_dictionaries(year)[1][cohort] + ")" for year in ct_cols_df.index]
#     ct_cols_df.plot.area(legend=False)
#     plt.xticks(ticks=(ct_cols_df.index), labels=x_labels, rotation=90)
#     plt_title = stat_type + ' of ' + cohort + " by " + geo_label
#     plt.title(plt_title)
#     plt.xlabel('Census Year (Cohort\'s Age)')
#     plt.ylabel(stat_type)
#     plt.tight_layout()
#     plt_fname = filename_helpers.get_graph_fname(stat_type, geo_label, 'area', cohort)
#     print("Saving area graph to", plt_fname)
#     plt.savefig(plt_fname)
#     plt.close()

def create_cohort_graph(data, stat_type, geo_name, cohort, graph_type):
    geo_label = filename_helpers.geo_titles[geo_name]
    print("Selecting data for", cohort, "cohort")
    cohort_data = data[data.index.get_level_values('cohort') == cohort]
    cohort_data.index = cohort_data.index.droplevel('cohort')
    ct_cols_df = cohort_data.unstack('geo_title')
    

    plt_title = stat_type + ' of ' + cohort + " Cohort by " + geo_label
    print("Creating", graph_type, "plot for", plt_title)

    fig, ax = plt.subplots(figsize=(9, 6.5))

    if (graph_type == 'area'):
        ax.stackplot(ct_cols_df,
                legend=False)
    else:
        ax.plot(ct_cols_df,
                legend=False)

    if geo_name in ['cd', 'csd']:
        ax.legend(loc = 'lower center')

    x_labels = [str(year) + " (" + cohort_helpers.get_age_and_cohort_dictionaries(year)[1][cohort] + ")" for year in ct_cols_df.index]
    ax.xticks(ticks=(ct_cols_df.index), labels=x_labels, rotation=90)
    plt_title = stat_type + ' of ' + cohort + " by " + geo_label
    ax.title(plt_title)
    ax.set_xlabel('Census Year (Cohort\'s Age)')
    ax.set_ylabel(stat_type)
    fig.tight_layout()
    plt_fname = filename_helpers.get_graph_fname(stat_type, geo_label, graph_type, cohort)
    print("Saving area graph to", plt_fname)
    plt.savefig(plt_fname)
    plt.close()

def create_geo_level_graphs(geo_name):
    location_quotients_fname = filename_helpers.get_stat_fname('Location Quotient', geo_name)
    location_quotients = pd.read_csv(location_quotients_fname)
    location_quotients = location_quotients.set_index(['census_year','cohort','geo_name'])

    for cohort in location_quotients.index.get_level_values('cohort').unique():
        create_cohort_graph(data=location_quotients,
                        stat_type='Location Quotient',
                        geo_name = geo_name,
                        cohort=cohort,
                        graph_type='line')
        
    proportions_fname = filename_helpers.get_stat_fname('Proportion', geo_name)
    proportions = pd.read_csv(proportions_fname)
    proportions = proportions.set_index(['census_year','cohort','geo_name'])

    for cohort in proportions.index.get_level_values('cohort').unique():
        create_cohort_graph(data=proportions,
                        stat_type='Proportion',
                        geo_name = geo_name,
                        cohort=cohort,
                        graph_type='line')
        
        create_cohort_graph(data=proportions,
                        stat_type='Proportion',
                        geo_name = geo_name,
                        cohort=cohort,
                        graph_type='area')
        