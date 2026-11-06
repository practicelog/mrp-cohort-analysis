import pandas as pd
import geopandas as gpd
import cohort_helpers
import folium
import filename_helpers

def create_cohort_folium_maps():
    ct_boundaries = gpd.read_file('data/boundaries/ct.gpkg', dtype={'CTUID', 'str'})
    ct_boundaries = ct_boundaries.set_index('CTUID')

    location_quotients_fname = filename_helpers.get_stat_fname('Location Quotient', "ct")
    location_quotients = pd.read_csv(location_quotients_fname, dtype={'geo_name' : 'str'})
    location_quotients = location_quotients.set_index(['census_year','cohort','geo_name'])

    for cohort in location_quotients.index.get_level_values('cohort').unique():
        print("Creating maps for cohort", cohort)
        lq_cohort = location_quotients[location_quotients.index.get_level_values('cohort') == cohort]
        lq_cohort.index = lq_cohort.index.droplevel('cohort')

        lq_years = lq_cohort.unstack('census_year')['statistic']
        new_cols = {x : "census_year_" + str(x) for x in lq_years.columns}
        lq_years = lq_years.rename(new_cols, axis=1)
        lq_years = ct_boundaries.join(lq_years, on='CTUID',how='left')

        m = folium.Map(location = [43.758258, -79.410041],zoom_start = 8 )
        base_map = folium.FeatureGroup(name='Basemap', overlay=True, control=False)
        folium.TileLayer('OpenStreetMap',
                         attr="OpenStreetMap").add_to(base_map)
        base_map.add_to(m)
        # https://stackoverflow.com/questions/61345801/featuregroup-layer-control-in-folium-only-one-active-layer
        lq_years = lq_years.dropna()

        for year in new_cols.keys():
            layer_name = str(year) + " (" + cohort_helpers.get_age_and_cohort_dictionaries(year)[1][cohort] + ")"

            stat_col = 'census_year_' + str(year)
            lq_years['id'] = lq_years.index
            lq_years['id'] = lq_years['id'].astype('float64')

            lq_years.explore(m=m,
                             column=stat_col,
                             scheme='Percentiles',
                             legend=True,
                             cmap='viridis',
                             legend_kwds=dict(),
                             name=layer_name,
                             tooltip=stat_col,
                             overlay=False
                             )

        map_title = "Location Quotients for " + cohort
        title_html = f'<h1 style="position:absolute;z-index:100000;left:40vw" >{map_title}</h1>'
        m.get_root().html.add_child(folium.Element(title_html))
        folium.LayerControl().add_to(m)
        m_fname = filename_helpers.get_folium_map_fname('Location Quotient', 'Census Tract', cohort)
        print("Saving to", m_fname)
        m.save(m_fname)

# create_cohort_folium_maps()