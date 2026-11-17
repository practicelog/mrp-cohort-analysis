import geopandas as gpd
import pandas as pd
import matplotlib.pyplot as plt
import helpers.filenames as filenames

boundary_file_folder = './data/boundaries/'

# Shapefiles were processed in QGIS from statcan zips to .gpkg files for each geography level

def get_shp(geo):
    shp_fname = filenames.get_shp_filename(geo)
    print("Reading shapefile for", geo, "from", shp_fname)
    return gpd.read_file(shp_fname)

def create_ct_area_lookup_table():
    gdf = get_shp('census_tract')
    lookup_table = gdf[['CTUID', 'LANDAREA']]
    lookup_table = lookup_table.rename({'CTUID' : "ctuid_2021",
                                        'LANDAREA' : 'area_km'}, axis=1)
    fname = filenames.get_census_tract_geo_lookup_table_fname('area_km')
    print("Saving census tract area lookup table to", fname)
    lookup_table.to_csv(fname)

def clip_boundaries_to_toronto_cma():
    # Get the Toronto CMA boundary 
    all_cma = get_shp('census_metropolitan_area')
    print("Isolating Toronto 2021 CMA boundary")
    toronto_cma = all_cma[all_cma['CMAUID'] == '535']

    #   If needed: plot Toronto CMA to check that it looks right
    # toronto_cma.plot()
    # plt.title("Toronto CMA")
    # # plt.show()
    # plt.clf()

    # clip geographies to the Toronto CMA and save in dictionary as geo : gdf
    print("Loading all geographies and clipping to Toronto CMA")
    toronto_geos = {}               # create collector for toronto cma clipped boundary files
    for geo in filenames.geography_fnames:    # iterate through each geography level
        gdf = get_shp(geo)                                          # read file
        print("Clipping to Toronto CMA")
        toronto_gdf = gdf.clip(toronto_cma)                         # clip to toronto cma boundary
        toronto_geos[geo] = toronto_gdf                             # collect in dictionary

    # create and save lookup tables between census tracts and higher-level geographies
    print("Matching census tracts to higher-level geographies")
    for geo in toronto_geos:
        geo_prefix = filenames.geo_prefixes[geo]
        if (geo != 'census_tract' and geo != 'census_metropolitan_area'):
            # spatially join census tracts on the higher-level geography
            print("Matching census tracts to", geo)
            intersections = gpd.overlay(toronto_geos['census_tract'], toronto_geos[geo], keep_geom_type=False)
            geo_name_col = geo_prefix.upper() + 'NAME'
            geo_id_col = geo_prefix.upper() + 'UID'

            # plot the relationship
            print("Plotting census tracts and", geo)
            base = intersections.plot(column=geo_name_col, 
                            legend=True,
                            legend_kwds={"loc": "center left", 
                                        "bbox_to_anchor": (1, 0.5)
                                        })
            toronto_geos[geo].boundary.plot(ax=base, 
                                edgecolor='black')
            geo_title = filenames.geo_titles[geo] + " to Census Tract Reference Map"
            plt.title(geo_title)
            plt_fname = filenames.get_geo_reference_map_fname(geo)
            print("Saving", geo_title, "to", plt_fname)
            plt.savefig(plt_fname)

            # save the lookup table
            lookup_table_fname = filenames.get_census_tract_geo_lookup_table_fname(geo)
            print("Saving lookup table to", lookup_table_fname)
            lookup_table = intersections[['CTUID', geo_id_col, geo_name_col]]
            lookup_table = lookup_table.rename({geo_id_col : 'geo_name',
                                                geo_name_col : 'geo_title',
                                                'CTUID' : 'ctuid_2021'}, axis=1)
            lookup_table.to_csv(lookup_table_fname, index=False)

create_ct_area_lookup_table()
clip_boundaries_to_toronto_cma()
