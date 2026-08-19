import pandas as pd
import geopandas as gpd
# import numpy as np
import cohort_helpers
import matplotlib.pyplot as plt
import numpy as np
import matplotlib.animation as animation
import folium
import branca.colormap as cm

# TODO: change dictionaries to lists and collectors

# Step 1: Read adjusted cohort counts by census tract
adjusted_ct_data = {
    1981 : pd.DataFrame(), 
    1986 : pd.DataFrame(), 
    1991 : pd.DataFrame(), 
    1996 : pd.DataFrame(), 
    2001 : pd.DataFrame(), 
    2006 : pd.DataFrame(), 
    2011 : pd.DataFrame(), 
    2016 : pd.DataFrame(), 
    2021 : pd.DataFrame()
}

for cohort in adjusted_ct_data:
    fname = './data/output/adjusted-age-by-ct/' + str(cohort) + '.csv'
    adjusted_ct_data[cohort] = pd.read_csv(fname, dtype={'ctuid_2021' : 'str'})
    # adjusted_ct_data[cohort] = pd.read_csv(fname, index_col='ctuid_2021')

all_data = pd.DataFrame(columns=['census_year', 'cohort', 'ctuid_2021', 'statistic'])
for year in adjusted_ct_data:
    this_year_df = adjusted_ct_data[year]
    ages_dict, cohort_dict = cohort_helpers.get_age_and_cohort_dictionaries(year)
    for cohort in cohort_dict.keys():
        cohort_colname = "c_" + cohort + "_in_" + str(year)
        if cohort_colname in this_year_df.columns:
            cohort_counts = this_year_df[['ctuid_2021', cohort_colname]]
            cohort_counts = cohort_counts.rename({cohort_colname : 'statistic'}, axis=1)
            cohort_counts['census_year'] = year
            cohort_counts['cohort'] = cohort
            all_data = pd.concat([all_data, cohort_counts])
    pop_total_counts = this_year_df[['ctuid_2021', 'pop_total']]
    pop_total_counts = pop_total_counts.rename({'pop_total' : 'statistic'}, axis=1)
    pop_total_counts['census_year'] = year
    pop_total_counts['cohort'] = 'all_cohorts'
    all_data = pd.concat([all_data, pop_total_counts])


# all_data.to_csv('data/output/all_adjusted_ct_cohort_counts.csv')

all_data = all_data.set_index(['census_year', 'cohort', 'ctuid_2021'])

cohort_in_cma = all_data.groupby(level=['census_year', 'cohort']).sum().replace(0, None)
people_in_ct = all_data.loc[all_data.index.get_level_values('cohort') == 'all_cohorts'].replace(0, None).droplevel('cohort')
people_in_cma = all_data.drop("all_cohorts", level='cohort', axis=0).groupby(level=['census_year']).sum()

location_quotients = (all_data / cohort_in_cma) / (people_in_ct / people_in_cma)
location_quotients = location_quotients.drop("all_cohorts", level='cohort', axis=0)

# location_quotients.to_csv('data/output/ct_location_quotients.csv')
ct_boundaries = gpd.read_file('data/boundaries/ct.gpkg', dtype={'CTUID', 'str'})
ct_boundaries = ct_boundaries.set_index('CTUID')


for cohort in location_quotients.index.get_level_values('cohort').unique():
    lq_cohort = location_quotients[location_quotients.index.get_level_values('cohort') == cohort]
    lq_cohort.index = lq_cohort.index.droplevel('cohort')

    # Line Graphs
    lq_cts = lq_cohort.unstack('ctuid_2021')
    plt_title = 'Location Quotient of ' + cohort + " by Census Tract"
    x_labels = [str(year) + "(" + cohort_helpers.get_age_and_cohort_dictionaries(year)[1][cohort] + ")" for year in lq_cts.index]
    lq_cts.plot(legend=False)
    plt.xticks(ticks=range(len(lq_cts)), labels=x_labels, rotation=90)
    plt_title = 'Location Quotient of ' + cohort + " by Census Tract"
    plt.title(plt_title)
    plt.xlabel('Census Year (Age)')
    plt.ylabel('Location Quotient')
    plt.tight_layout()
    plt_fname = 'data/output/lq-graphs/ct/location_quotient_ct_' + cohort + ".png"
    plt.savefig(plt_fname)
    plt.close()

    # Maps
    lq_years = lq_cohort.unstack('census_year')['statistic']
    new_cols = {x : "census_year_" + str(x) for x in lq_years.columns}
    lq_years = lq_years.rename(new_cols, axis=1)
    lq_years = ct_boundaries.join(lq_years, on='CTUID',how='left')
    
    # max_stat = lq_years[new_cols.values()].max().max()
    max_stat = 2    # for readability
    min_stat = lq_years[new_cols.values()].min().min()

    for year in new_cols.keys():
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
        plt_fname = 'data/output/lq-graphs/ct-year-maps/location_quotient_ct_' + cohort + "_in_" + col + ".png"
        plt.savefig(plt_fname)
        plt.close()

    m = folium.Map(location = [43.758258, -79.410041],zoom_start = 8 )
    # lq_years['CTUID'] = lq_years.index
    lq_years = lq_years.dropna()
    linear_cmap = cm.LinearColormap(
        ['yellow', 'green', 'purple'],
        vmin=min_stat,
        vmax=max_stat,
        caption="Location Quotient"
    )
    for year in new_cols.keys():
        col = new_cols[year]
        lq_year_dict = pd.to_numeric(lq_years[col], errors='coerce').fillna(0)
        # folium.Choropleth(
        #     geo_data=lq_years,
        #     data=lq_years,
        #     columns=['CTUID', col],
        #     key_on='feature.properties.CTUID',
        #     name=col,
        #     fill_color= 'viridis',
        #     vmax=max_stat,
        #     vmin=min_stat
        # ).add_to(m)
        # https://python-visualization.github.io/folium/latest/user_guide/geojson/geojson_popup_and_tooltip.html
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
        folium.GeoJson(
            lq_years,
            style_function = lambda feature: {
                'fillColor' : linear_cmap(lq_year_dict[feature['id']]),
                'fillOpacity' : 0.75,
                'color' : 'white',
                'weight' : 0.5
            },
            name=layer_name,
            tooltip=tooltip
        ).add_to(m)
    linear_cmap.add_to(m)

    # Add CMA boundaries for each year
    for year in new_cols.keys():
        cma_fname = 'data/boundaries/cma-boundaries/TorontoCMA' + str(year) + ".gpkg"
        cma_boundary = gpd.read_file(cma_fname).to_crs(ct_boundaries.crs)
        cma_layer_name = 'Toronto CMA in ' + str(year)
        folium.GeoJson(
            cma_boundary,
            style_function = lambda feature: {
                'fillOpacity' : 0,
                'color' : 'black',
                'weight' : 2              
            },
            name=cma_layer_name
        ).add_to(m)

    map_title = "Cohort Born in " + cohort
    title_html = f'<h1 style="position:absolute;z-index:100000;left:40vw" >{map_title}</h1>'
    m.get_root().html.add_child(folium.Element(title_html))
    folium.LayerControl().add_to(m)
    m_fname = "data/output/lq-graphs/ct-folium/cohort_ct_" + cohort + ".html"
    m.save(m_fname)