import pandas as pd
import geopandas as gpd
# import numpy as np
import cohort_helpers
import matplotlib.pyplot as plt
import numpy as np
import matplotlib.animation as animation
import folium
import branca.colormap as cm
import filename_helpers

def create_cohort_folium_maps():
    ct_boundaries = gpd.read_file('data/boundaries/ct.gpkg', dtype={'CTUID', 'str'})
    ct_boundaries = ct_boundaries.set_index('CTUID')

    location_quotients_fname = filename_helpers.get_stat_fname('Location Quotient', "Census Tract")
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
        
        max_stat = lq_years[new_cols.values()].max().max()
        # max_stat = 4    # for readability
        min_stat = lq_years[new_cols.values()].min().min()

        m = folium.Map(location = [43.758258, -79.410041],zoom_start = 8 )
        base_map = folium.FeatureGroup(name='Basemap', overlay=True, control=False)
        folium.TileLayer(tiles='OpenStreetMap').add_to(base_map)
        base_map.add_to(m)
        # https://stackoverflow.com/questions/61345801/featuregroup-layer-control-in-folium-only-one-active-layer
        lq_years = lq_years.dropna()
        # linear_cmap = cm.LinearColormap(
        #     ['yellow', 'green', 'purple'],
        #     vmin=min_stat,
        #     vmax=max_stat,
        #     caption="Location Quotient"
        # )
        for year in new_cols.keys():
            col = new_cols[year]
            lq_year_dict = pd.to_numeric(lq_years[col], errors='coerce').fillna(0)

            tooltip = folium.GeoJsonTooltip(
            fields=[col],
            aliases=['LQ:'],
            localize=True,
            sticky=False,
            labels=True,
            style="""
                background-color: #F0EFEF;
                border: 2px solid black;
                border-radius: 3px;
                box-shadow: 3px;
            """,
            max_width=800,
            )

            layer_name = str(year) + " (" + cohort_helpers.get_age_and_cohort_dictionaries(year)[1][cohort] + ")"
            # folium.GeoJson(
            #     lq_years,
            #     style_function = lambda feature: {
            #         'fillColor' : linear_cmap(lq_year_dict[feature['id']]),
            #         'fillOpacity' : 0.75,
            #         'color' : 'white',
            #         'weight' : 0.5
            #     },
            #     name=layer_name,
            #     tooltip=tooltip
            # ).add_to(m)
            stat_col = 'census_year_' + str(year)
            lq_years['id'] = lq_years.index
            lq_years['id'] = lq_years['id'].astype('float64')
            geo_data = lq_years.to_json(drop_id=True)

            thresholds = [0, 
                          lq_years[stat_col].quantile(0.1),
                          lq_years[stat_col].quantile(0.2),
                          lq_years[stat_col].quantile(0.3),
                          lq_years[stat_col].quantile(0.4),
                          lq_years[stat_col].quantile(0.5),
                          lq_years[stat_col].quantile(0.6),
                          lq_years[stat_col].quantile(0.7),
                          lq_years[stat_col].quantile(0.8),
                          lq_years[stat_col].quantile(0.9),
                          lq_years[stat_col].max()
                          ]
            # cohort_year_choropleth = folium.Choropleth(
            #     geo_data = lq_years,
            #     data = lq_years,
            #     columns = ['id', stat_col],
            #     key_on='feature.properties.id',
            #     name=layer_name,
            #     overlay=False,
            #     threshold_scale = thresholds,
            #     fill_color= 'YlGnBu'
            # )
            # cohort_year_choropleth.geojson.add_child(tooltip)
            # cohort_year_choropleth.add_to(m)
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
        # linear_cmap.add_to(m)

        # # Add CMA boundaries for each year
        # for year in new_cols.keys():
        #     cma_fname = 'data/boundaries/cma-boundaries/TorontoCMA' + str(year) + ".gpkg"
        #     cma_boundary = gpd.read_file(cma_fname).to_crs(ct_boundaries.crs)
        #     cma_layer_name = 'Toronto CMA in ' + str(year)
        #     folium.GeoJson(
        #         cma_boundary,
        #         style_function = lambda feature: {
        #             'fillOpacity' : 0,
        #             'color' : 'black',
        #             'weight' : 2              
        #         },
        #         name=cma_layer_name
        #     ).add_to(m)

        map_title = "Location Quotients for " + cohort
        title_html = f'<h1 style="position:absolute;z-index:100000;left:40vw" >{map_title}</h1>'
        m.get_root().html.add_child(folium.Element(title_html))
        folium.LayerControl().add_to(m)
        m_fname = "data/output/location-quotient/census-tract/folium/lq_map_of_cohort_" + cohort + ".html"
        print("Saving to", m_fname)
        m.save(m_fname)

create_cohort_folium_maps()