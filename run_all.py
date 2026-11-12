import census_tract_adjustor
import boundary_file_processing
import calculate_statistics
import create_graphs as create_graphs
import create_flat_maps
import create_folium_maps
import filename_helpers

census_tract_adjustor.adjust_census_tract_populations_to_2021()
# boundary_file_processing.clip_boundaries_to_toronto_cma()

for geo_name in filename_helpers.geo_titles:
    if (geo_name != 'cma'):
        calculate_statistics.calculate_statistics(calculate_statistics.concatenate_all_data(), geo_name)
        # create_graphs.create_geo_level_graphs(geo_name)
        # if(geo_name == 'toronto' or geo_name == 'church_wellesley'):
        #     create_graphs.create_case_study_graph(geo_name)
# create_flat_maps.create_cohort_maps()
# create_folium_maps.create_cohort_folium_maps()