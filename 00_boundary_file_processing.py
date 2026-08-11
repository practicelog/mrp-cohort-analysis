import geopandas as gpd
import pandas as pd
import matplotlib.pyplot as plt

boundary_file_folder = './data/boundaries/'
geography_fnames = {
    'cd' : 'lcd_000a21a_e',     # census division
    'cma' : 'lcma000a21a_e',   # census metropolitan area
    'csd' : 'lcsd000a21a_e',   # census subdivision
    'ct' : 'lct_000a21a_e',     # census tract
    'fed' : 'lfed000a21a_e',   # federal electoral district !! Not working !!
}

def get_shp(geo):
    fname = boundary_file_folder + geography_fnames[geo] + '/' + geography_fnames[geo] + '.shp'
    return gpd.read_file(fname)

# Get the Toronto CMA boundary 
all_cma = get_shp('cma')
toronto_cma = all_cma[all_cma['CMAUID'] == '535']

# toronto_cma.plot()  # check that it looks right
# plt.title("Toronto CMA")
# # plt.show()
# plt.clf()

# clip geographies to the Toronto CMA and save in dictionary as geo : gdf
toronto_geos = {}               # create collector for toronto cma clipped boundary files
for geo in geography_fnames:    # iterate through each geography level
    gdf = get_shp(geo)                                          # read file
    toronto_gdf = gdf.clip(toronto_cma)                         # clip to toronto cma boundary
    toronto_geos[geo] = toronto_gdf                             # collect in dictionary

# create and save lookup tables between census tracts and higher-level geographies
for geo in toronto_geos:
    if (geo != 'ct' and geo != 'cma'):
        # spatially join census tracts on the higher-level geography
        intersections = gpd.overlay(toronto_geos['ct'], toronto_geos[geo], keep_geom_type=False)
        geo_name_col = geo.upper() + 'NAME'
        geo_id_col = geo.upper() + 'UID'

        # plot the relationship
        base = intersections.plot(column=geo_name_col, 
                          legend=True,
                          legend_kwds={"loc": "center left", 
                                       "bbox_to_anchor": (1, 0.5)
                                       })
        toronto_geos[geo].boundary.plot(ax=base, 
                               edgecolor='black')
        geo_title = geo + " census tract reference"
        plt.title(geo_title)
        plt_fname = boundary_file_folder + geo + '_ct_ref.png'
        plt.savefig(plt_fname)

        # save the lookup table
        lookup_table = intersections[['CTUID', geo_id_col, geo_name_col]]
        lookup_table_fname = 'data/ct-lookup-tables/ct_' + geo + "_lookup_table.csv"
        lookup_table.to_csv(lookup_table_fname)