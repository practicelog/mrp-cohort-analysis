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

# clip geographies to the Toronto CMA
toronto_geos = {}               # create collector for toronto cma clipped boundary files
for geo in geography_fnames:    # iterate through each geography level
    gdf = get_shp(geo)                                          # read file
    toronto_gdf = gdf.clip(toronto_cma)                         # clip to toronto cma boundary
    toronto_geos[geo] = toronto_gdf                             # collect in dictionary

    # geo_clipped_fname = boundary_file_folder + geo + ".gpkg"    # save to file
    # toronto_gdf.to_file(geo_clipped_fname, driver='GPKG')
    
    # toronto_gdf.plot()                                  # plot this geography's boundaries
    # plt.title(geo)
    # geo_map_fname = boundary_file_folder + geo + ".png" # save map to file
    # plt.savefig(geo_map_fname)

# create lookup tables between census tracts and higher-level geographies
for geo in toronto_geos:
    if (geo != 'ct' and geo != 'cma'):
        intersections = gpd.overlay(toronto_geos['ct'], toronto_geos[geo], keep_geom_type=False)
        intersections['area'] = intersections.geometry.area
        intersections = intersections.sort_values(by='area')
        intersections = intersections.drop_duplicates(subset='CTUID',   # FEDERAL ELECTORAL DISTRICTS NOT WORKING
                                                      keep='last')
    
        # lookup_table = toronto_geos['ct'].sjoin(toronto_geos[geo], how='left', predicate='intersects')
        # None, 'overlaps', 'contains_properly', 'dwithin', 'covered_by', 'crosses', 'covers', 'contains', 'touches', 'within', 'intersects'
        geo_colname = geo.upper() + 'NAME'
        base = intersections.plot(column=geo_colname, 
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