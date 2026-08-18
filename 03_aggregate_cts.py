import pandas as pd
import matplotlib.pyplot as plt
import cohort_helpers

# Dictionary of the features to aggregate on
aggregate_grouping_colnames = {'fed' : 'FEDUID', 
                      'csd' : 'CSDUID', 
                      'cd' : 'CDUID'}

aggregate_grouping_labels = {'fed' : 'Federal Electoral District', 
                      'csd' : 'Census Subdivision', 
                      'cd' : 'Census Division'}

# List of all studied cohorts
cohorts = cohort_helpers.get_all_cohorts()

# Process cohort data by each grouping (feature to aggregate on)
for grouping in aggregate_grouping_colnames:
    # Match census tracts to new grouping
    ct_feature_lookup_table_fname = 'data/ct-lookup-tables/ct_' + grouping + "_lookup_table.csv" 
    ct_feature_lookup_table = pd.read_csv(ct_feature_lookup_table_fname, index_col=0, dtype={'FEDUID' : 'str'})

    # Get text names of new grouping categories
    legend_col = grouping.upper() + "NAME"
    legend_name_lookup = dict(zip(ct_feature_lookup_table[aggregate_grouping_colnames[grouping]],
                                  ct_feature_lookup_table[legend_col]))

    # Iterate through each cohort's data
    for cohort in cohorts:
        # Read the count data (rows: CTs, cols: cohort in each year)
        raw_counts_fname = 'data/output/adjusted-ct-counts-by-cohort/' + cohort + '.csv'
        raw_counts_df = pd.read_csv(raw_counts_fname)

        merged = pd.merge(raw_counts_df, ct_feature_lookup_table, 
                          how='left',
                          left_on= 'ctuid_2021',
                          right_on='CTUID')
        merged = merged.drop([legend_col, 'CTUID', 'ctuid_2021'], axis=1)

        aggregated = merged.groupby(by=aggregate_grouping_colnames[grouping]).sum()

        output_folder = 'data/output/aggregated-cohort-counts/' + grouping + "/"
        data_fname = output_folder + cohort + '.csv'
        aggregated.to_csv(data_fname)

        cohorts_df = aggregated.transpose()
        cohorts_df = cohorts_df.set_index(cohorts_df.index.str[-4:])
        cohorts_df = cohorts_df.rename(columns=legend_name_lookup)

        plot_title = "Count of " + cohort.replace("_", "-") + " cohort by " + grouping
        cohorts_df.plot(kind='line', 
                        alpha = 0.5, 
                        title=plot_title, 
                        figsize=(6.5,9), 
                        )
        plt.legend(loc='center left', bbox_to_anchor=[1, 0.5])
        plt.tight_layout()

        plot_fname = output_folder + grouping + "_" + cohort + "_line-graph.png"
        plt.savefig(plot_fname)
        plt.close()
