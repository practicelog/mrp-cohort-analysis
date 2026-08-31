import pandas as pd
import geopandas as gpd
# import numpy as np
import cohort_helpers
import matplotlib.pyplot as plt
import numpy as np
import matplotlib.animation as animation
import branca.colormap as cm
import filename_helpers

def create_cohort_maps():
    ct_boundaries = gpd.read_file('data/boundaries/ct.gpkg', dtype={'CTUID', 'str'})
    ct_boundaries = ct_boundaries.set_index('CTUID')

    location_quotients_fname = filename_helpers.get_stat_fname('Location Quotient', "Census Tract")
    location_quotients = pd.read_csv(location_quotients_fname, dtype={'geo_name' : 'str'})
    location_quotients = location_quotients.set_index(['census_year','cohort','geo_name'])

    for cohort in location_quotients.index.get_level_values('cohort').unique():
        lq_cohort = location_quotients[location_quotients.index.get_level_values('cohort') == cohort]
        lq_cohort.index = lq_cohort.index.droplevel('cohort')

        # Maps
        lq_years = lq_cohort.unstack('census_year')['statistic']
        new_cols = {x : "census_year_" + str(x) for x in lq_years.columns}
        lq_years = lq_years.rename(new_cols, axis=1)
        lq_years = ct_boundaries.join(lq_years, on='CTUID',how='left')
        
        # max_stat = lq_years[new_cols.values()].max().max()
        max_stat = 2    # for readability
        min_stat = lq_years[new_cols.values()].min().min()

        for year in new_cols.keys():
            print("Creating map for cohort", cohort, 'in', str(year))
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
            plt_fname = filename_helpers.get_flat_map_fname('Location Quotient', 'Census Tract', cohort, year)
            plt.savefig(plt_fname)
            plt.close()
