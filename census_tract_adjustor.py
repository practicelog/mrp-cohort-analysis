import pandas as pd
import cohort_helpers
import filename_helpers
import matplotlib.pyplot as plt
import geopandas as gpd
import folium
import numpy as np
import sys

def get_crosswalk_table(year, cma_code='535'):
    crosswalk_fname = filename_helpers.get_crosswalk_fname(year)
    print("Reading crosswalk table", crosswalk_fname)
    crosswalk_table = pd.read_csv(crosswalk_fname,
                                dtype={'source_ctuid' : 'str', 'target_ctuid' : 'str'})
    crosswalk_table = crosswalk_table[crosswalk_table['target_ctuid'].str.startswith(cma_code)]
    return crosswalk_table

def adjust_census_tract_characteristics_to_2021(year):
    ct_characteristics_raw = pd.read_csv(filename_helpers.get_ct_characteristics_raw_data_fname(year), 
                                         dtype={'source_ctuid' : 'str'})
    if(year == 2021):
        ct_characteristics = ct_characteristics_raw.set_index('source_ctuid')
    else:
        crosswalk_table = get_crosswalk_table(year)
        # Read census tract characteristic data
        ct_characteristics_raw = pd.read_csv(filename_helpers.get_ct_characteristics_raw_data_fname(year), 
                                                dtype={'source_ctuid' : 'str'})
        ct_characteristics_merged = pd.merge(left=ct_characteristics_raw,
                                                right=crosswalk_table,
                                                how="right",
                                                left_on="source_ctuid",
                                                right_on="source_ctuid",
                                                indicator=True)
        ct_characteristics_merged = ct_characteristics_merged.set_index(['source_ctuid', 'target_ctuid'])
        ct_characteristics_merged = ct_characteristics_merged.fillna(np.nan)
        ct_characteristics_adjusted = ct_characteristics_merged[[]]
        pop_weighted_cols = ['pop_total', 
                            'commute_total', 'commute_transit', 'commute_walk', 'commute_bicycle', 'commute_other',
                            'mobility_status_non_movers', 'mobility_status_same_csd', 'mobility_status_different_csd', 'mobility_status_different_province', 'mobility_status_outside_canada']
        dwell_weighted_cols = ['dwell_total', 'hhld_total',
                            'dwell_structure_single_detached', 'dwell_structure_apt_5_plus_storeys',
                            'hhld_persons_1', 'hhld_persons_4_plus',
                            'hhld_families_non_family',
                            'dwell_tenure_tenant',
                            'dwell_bedrooms_0_to_1']
        for col in pop_weighted_cols:
            if col in ct_characteristics_merged.columns:
                ct_characteristics_adjusted[col] = pd.to_numeric(ct_characteristics_merged[col], errors='coerce') * ct_characteristics_merged['w_pop']
        
        for col in dwell_weighted_cols:
            if col in ct_characteristics_merged.columns:
                ct_characteristics_adjusted[col] = pd.to_numeric(ct_characteristics_merged[col], errors='coerce') * ct_characteristics_merged['w_dwe']

        ct_characteristics = ct_characteristics_adjusted.groupby('target_ctuid').sum()
    ct_characteristics.index.names = ['ctuid_2021']
    ct_characteristics.to_csv(filename_helpers.get_ct_characteristic_adjusted_counts_fname(year))



    # all columns (2016)
    # pop_weighted_cols = ['pop_total', 
    #                      'commute_total', 'commute_auto_driver', 'commute_auto_passenger', 'commute_transit', 'commute_walk', 'commute_bicycle', 'commute_other',
    #                      'mobility_status_non_movers', 'mobility_status_same_csd', 'mobility_status_different_csd', 'mobility_status_different_province', 'mobility_status_outside_canada']
    # dwell_weighted_cols = ['dwell_total', 'hhld_total',
    #                        'dwell_structure_single_detached', 'dwell_structure_apt_5_plus_storeys', 'dwell_structure_semi_detached', 'dwell_structure_row_house','dwell_structure_duplex', 'dwell_structure_apt_less_than_5_storeys', 'dwell_structure_single_attached', 'dwell_structure_movable',
    #                        'hhld_persons_1', 'hhld_persons_2', 'hhld_persons_3',
    #                        'hhld_persons_4_plus', 'hhld_persons_4', 'hhld_persons_5_plus',
    #                        'hhld_families_1', 'hhld_families_multiple', 'hhld_families_non_family',
    #                        'dwell_tenure_owner', 'dwell_tenure_tenant', 'dwell_tenure_band_housing',
    #                        'dwell_bedrooms_0_to_1', 'dwell_bedrooms_2', 'dwell_bedrooms_3', 'dwell_bedrooms_4_plus',
    #                        'dwell_cost_tenant', 'dwell_cost_owner',]

for year in cohort_helpers.get_years_range():
    adjust_census_tract_characteristics_to_2021(year)

def create_merge_errors_folium_map(pop_merge_errors_collector):
    print("Mapping merge errors")
    ct_boundaries = gpd.read_file(filename_helpers.get_shp_filename('ct'), dtypes={'CTUID': 'str'})
    ct_boundaries = ct_boundaries.rename({'CTUID' : 'target_ctuid'}, axis=1)
    m = folium.Map(location = [43.758258, -79.410041],zoom_start = 8 )
    for year in pop_merge_errors_collector['year'].unique().tolist():
            merge_errors_year = pop_merge_errors_collector[pop_merge_errors_collector['year'] == year]
            ct_boundaries_year = ct_boundaries[ct_boundaries['target_ctuid'].isin(merge_errors_year['target_ctuid'])]
            # ct_boundaries_year = ct_boundaries_year.join(merge_errors_year,
                                                        #  on='target_ctuid')
            tooltip = folium.GeoJsonTooltip(
                fields=["target_ctuid"],
                aliases=["2021 CTUID:"],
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
            folium.GeoJson(ct_boundaries_year,
                        tooltip=tooltip,
                        name=str(year)
                        ).add_to(m)
    
            # Add CMA boundary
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
    
    map_title = "Merge Errors"
    title_html = f'<h1 style="position:absolute;z-index:100000;left:40vw" >{map_title}</h1>'
    m.get_root().html.add_child(folium.Element(title_html))
    folium.LayerControl().add_to(m)

    m_fname = filename_helpers.get_merge_errors_map_fname()
    m.save(m_fname)

def adjust_census_tract_populations_to_2021():
    pop_merge_indicators_collector = pd.DataFrame(columns=['year', 'type', 'count'])
    pop_merge_errors_collector = pd.DataFrame(columns=['year', '_merge', 'input_ctuid', 'source_ctuid', 'target_ctuid', 'w_pop'])
        # merge error collectors only check for population merge errors

    # Step 1: Clean up ctuid naming conventions, rename columns with cohort names
    for year in cohort_helpers.get_years_range():
        print("Cleaning up column names and aggregating gendered counts for census year", str(year))
        raw_data_fname = filename_helpers.get_age_by_ct_raw_fname(year)
        print("Reading", raw_data_fname)
        df = pd.read_csv(raw_data_fname, dtype={'ct_name' : 'str', 'ctuid' : 'str', 'cma_number' : 'str'})
            # Raw counts contain neighbouring CMA's where required (1981, 1986). Check merge errors file for missing CTs.
        print("Cleaning up CTUID naming conventions")
        processed_df = pd.DataFrame()
        if 'ctuid' in df.columns:
            processed_df['input_ctuid'] = df['ctuid']
        else:
            print("Merging CMA number and CT name")
            if((year == 1981) or (year == 1991)):
                processed_df['input_ctuid'] = df['cma_number'] + "0" + df['ct_name']
            else:
                processed_df['input_ctuid'] = df['cma_number'] + df['ct_name']
        print("Copying total population count")
        processed_df['pop_total'] = df['pop_total']

        # Rename columns with cohort names
        print("Renaming age group columns with birth-year cohort names")
        age_dict, cohort_dict = cohort_helpers.get_age_and_cohort_dictionaries(year)
        for age_group in age_dict:
            og_col = "pop_" + age_group
            if og_col not in df.columns:
                print("Aggregating female and male population counts for", age_group, "in", year)
                f_col = "pop_f_" + age_group
                m_col = "pop_m_" + age_group
                if f_col in df.columns:
                    processed_df[og_col] = df[f_col] + df[m_col]
                else:
                    print("No female, male, or combined column found for", age_group, "in", year, ": cohort", age_dict[age_group])
            else:
                processed_df[og_col] = df[og_col]

            cohort_colname = "c_" + age_dict[age_group] + "_in_" + str(year)
            processed_df.rename(columns={og_col : cohort_colname}, inplace=True, errors='ignore')
        unadjusted_counts_fname = filename_helpers.get_cohort_by_ct_unadjusted_counts_fname(year)
        print("Saving unadjusted census tract by cohort counts for census year", year, "to", unadjusted_counts_fname)
        processed_df.to_csv(unadjusted_counts_fname)

        # Step 2: Adjust counts by crosswalk tables to convert historical CTs to 2021
        population_adjusted_df = pd.DataFrame()
        if (year != 2021):
            print("Adjusting census tract by cohort population counts for", str(year), "to 2021 census tracts")
            crosswalk_table = get_crosswalk_table(year)
            print("Merging crosswalk table with population counts for", str(year))
            og_cols = processed_df.columns.drop('input_ctuid').to_list()

            processed_df["input_ctuid"] = processed_df['input_ctuid'].astype('str')
            crosswalk_table["source_ctuid"] = crosswalk_table['source_ctuid'].astype('str')

            merged_df = pd.merge(left=processed_df,
                        right=crosswalk_table,
                        how="right",                 
                        left_on="input_ctuid",
                        right_on="source_ctuid",
                        indicator=True)

            merged_df = merged_df.fillna(np.nan)

            # Check results of merge
            print("Merge indicators for ", year, ":", sep='')
            merge_indicators = pd.DataFrame(merged_df._merge.value_counts(), columns=['count'])
            merge_indicators['year'] = year
            merge_indicators['type'] = merge_indicators.index
            pop_merge_indicators_collector = pd.concat([pop_merge_indicators_collector, merge_indicators])

            merge_errors = merged_df[((merged_df._merge == 'left_only') | (merged_df._merge == 'right_only'))]
            merge_errors = merge_errors[['_merge', 'input_ctuid', 'source_ctuid', 'target_ctuid', 'w_pop']]
            merge_errors['year'] = year
            pop_merge_errors_collector = pd.concat([pop_merge_errors_collector, merge_errors])

            # Join with crosswalk table


            print("Multiplying population count columns by w_pop")
            for col in og_cols:
                merged_df[col] = merged_df[col].astype("float64")
                merged_df[col] = merged_df[col] * merged_df['w_pop']
            og_cols.insert(0, 'target_ctuid')
            counts_df = merged_df[og_cols]
            counts_df = counts_df.rename({"target_ctuid" : "ctuid_2021"}, axis=1)

            # Adjust population counts by population weights
            print("Grouping and summing weighted census year", str(year), "population counts by 2021 CTUID")
            population_adjusted_df = counts_df.groupby(by= "ctuid_2021").sum()



            # Group and sum weighted characteristics by 2021 CTUID
            # characteristics_adjusted_df = characteristic_counts_df.groupby(by='ctuid_2021').sum()
        else:
            print("Cleaning 2021 population by census tract and cohort data")
            population_adjusted_df = processed_df.rename(columns={"input_ctuid": "ctuid_2021"})
            population_adjusted_df = population_adjusted_df.set_index('ctuid_2021')
            population_adjusted_df = population_adjusted_df.drop(['5350000.00'])
        
        population_output_fname = filename_helpers.get_cohort_by_ct_adjusted_counts_fname(year)
        print("Saving adjusted census tract population counts by cohort to", population_output_fname)
        population_adjusted_df.to_csv(population_output_fname)

    print("Saving plot of merge indicators to", filename_helpers.get_merge_results_plot_fname())
    pop_merge_indicators_collector = pop_merge_indicators_collector.set_index(['year', 'type'])
    merge_indicators_exploded = pop_merge_indicators_collector.unstack(level='type')
    merge_indicators_exploded.plot.bar()
    plt.savefig(filename_helpers.get_merge_results_plot_fname())

    print("Saving merge errors to", filename_helpers.get_merge_errors_data_fname())
    pop_merge_errors_collector = pop_merge_errors_collector[~ pop_merge_errors_collector['source_ctuid'].isin(['-1'])]   
        # -1 is the flag for a 2021 ctuid with no corresponding historical ctuid, so -1 is not an error 
    pop_merge_errors_collector.to_csv(filename_helpers.get_merge_errors_data_fname())

    create_merge_errors_folium_map(pop_merge_errors_collector)

adjust_census_tract_populations_to_2021()