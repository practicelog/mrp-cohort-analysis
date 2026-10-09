import pandas as pd
import cohort_helpers
import filename_helpers
import matplotlib.pyplot as plt

def get_stat_df(stat_type, geo_name):
    stat_fname = filename_helpers.get_stat_fname(stat_type, geo_name)
    stats = pd.read_csv(stat_fname)
    stats = stats.drop('geo_name', axis=1)
    stats = stats.set_index(['census_year','cohort', 'geo_title'])
    return stats

def create_graph(data, 
                 stat_type,
                 graph_type, 
                 geo_name,
                 geo_label,
                 plt_title, 
                 xtitle):
    print("Creating", graph_type, "plot for", plt_title)

    fig = plt.figure(figsize=(9, 6.5),
                    #    layout='constrained'
                        )
    ax = plt.subplot(111)

    if (graph_type == 'area'):
        data.plot.area(ax=ax,
                                legend=False)
    else:
        ax.plot(data)


    # x_labels = [str(year) + " (" + cohort_helpers.get_age_and_cohort_dictionaries(year)[1][cohort] + ")" for year in geo_cols_df.index]
    # ax.set_xticks(ticks=(data.index), labels=x_labels, rotation=90)
    # ax.set_xticks(ticks=(data.index), rotation=90)
    
    ax.set_title(plt_title)
    ax.set_xlabel(xtitle)
    ax.set_ylabel(stat_type)
    ax.legend(data.columns)
    fig.tight_layout()
    plt_fname = filename_helpers.get_graph_fname(stat_type, geo_label, graph_type, 'case_study')
    print("Saving", graph_type, "graph to", plt_fname)
    plt.savefig(plt_fname)
    plt.close()

def create_case_study_graph(case_study_name):
    geo_label = filename_helpers.geo_titles[case_study_name]
    data = get_stat_df('Location Quotient', case_study_name)
    case_study_data = data[data.index.get_level_values('geo_title') == geo_label]
    case_study_data.index = case_study_data.index.droplevel('geo_title')
    case_study_data = case_study_data.unstack('cohort')
    case_study_data.columns = case_study_data.columns.get_level_values(1)

    plt_title = 'Location Quotient of Cohorts in ' + geo_label + ' (CMA basis)'
    create_graph(case_study_data,
                 'Location Quotient',
                 'line',
                 case_study_name,
                 geo_label,
                 plt_title,
                 xtitle='Census Year')
    

def create_cohort_graph(data, stat_type, geo_name, cohort, graph_type):
    geo_label = filename_helpers.geo_titles[geo_name]
    print("Selecting data for", cohort, "cohort")
    cohort_data = data[data.index.get_level_values('cohort') == cohort]
    cohort_data.index = cohort_data.index.droplevel('cohort')
    geo_cols_df = cohort_data.unstack('geo_title')
    geo_cols_df.columns = geo_cols_df.columns.get_level_values(1)
    
    plt_title = stat_type + ' of ' + cohort + " Cohort by " + geo_label
    print("Creating", graph_type, "plot for", plt_title)

    fig = plt.figure(figsize=(9, 6.5),
                    #    layout='constrained'
                       )
    ax = plt.subplot(111)

    if (graph_type == 'area'):
        geo_cols_df.plot.area(ax=ax,
                              legend=False)
    else:
        ax.plot(geo_cols_df)

# https://matplotlib.org/stable/users/explain/axes/legend_guide.html
# https://stackoverflow.com/questions/4700614/how-to-put-the-legend-outside-the-plot
    if geo_name in ['cd', 'csd', 'fed']:
        # TODO: turn this into a dictionary of geo : ncols? easier to modify for other CMAs
        if geo_name == 'fed':
            ncols = 2
        else:
            ncols = 1
        box = ax.get_position()
        ax.set_position([box.x0, box.y0+0.1, box.width * 0.5, box.height*0.75])

        if graph_type == 'area':
            ax.legend(loc='center left', bbox_to_anchor=(1.05, 0.5), 
                    ncols=ncols, 
                    mode="expand", 
                    borderaxespad=0.,
                    )
        else:
            col_labels = geo_cols_df.columns.to_list()
            ax.legend(labels=col_labels,
                    loc='center left', bbox_to_anchor=(1, 0.5), 
                    borderaxespad=0.,
                    ncols=ncols, 
                    mode="expand", 
                    )

    x_labels = [str(year) + " (" + cohort_helpers.get_age_and_cohort_dictionaries(year)[1][cohort] + ")" for year in geo_cols_df.index]
    ax.set_xticks(ticks=(geo_cols_df.index), labels=x_labels, rotation=90)
    plt_title = stat_type + ' of ' + cohort + " by " + geo_label
    ax.set_title(plt_title)
    ax.set_xlabel('Census Year (Cohort\'s Age)')
    ax.set_ylabel(stat_type)
    # fig.tight_layout()
    plt_fname = filename_helpers.get_graph_fname(stat_type, geo_label, graph_type, cohort)
    print("Saving", graph_type, "graph to", plt_fname)
    plt.savefig(plt_fname)
    plt.close()


# TODO: Separate into two levels, so stat type is parameterized
def create_geo_level_graphs(geo_name):
    location_quotients = get_stat_df('Location Quotient', geo_name)

    for cohort in location_quotients.index.get_level_values('cohort').unique():
        create_cohort_graph(data=location_quotients,
                        stat_type='Location Quotient',
                        geo_name = geo_name,
                        cohort=cohort,
                        graph_type='line')
        
    proportions = get_stat_df('Proportion', geo_name)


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

    counts = get_stat_df('Count', geo_name)

    for cohort in counts.index.get_level_values('cohort').unique():
        create_cohort_graph(data=counts,
                            stat_type="Count",
                            geo_name=geo_name,
                            cohort=cohort,
                            graph_type='area')
        
