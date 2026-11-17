import helpers.filenames as filenames
import pandas as pd
import matplotlib.pyplot as plt
import calculate_statistics

church_wellesley_ct_names = {'5350063.03' : 'Church-Wellesley',
                      '5350063.04' : 'Church-Wellesley',
                      '5350063.05' : 'Church-Wellesley',
                      '5350063.06' : 'Church-Wellesley',
                      '5350064.00' : 'Church-Wellesley',
                      '5350066.00' : 'Church-Wellesley', # also includes Winchester Park block (sherbourne/wellesley/parliament/carlton)
                    }

all_counts_fname = filenames.get_all_counts_data_fname()
all_counts = pd.read_csv(all_counts_fname, dtype = {'ctuid_2021' : 'str'})
all_counts = all_counts.drop(all_counts.columns[0], axis=1)
# all_counts['church_wellesley'] = all_counts['ctuid_2021'].isin(church_wellesley_ct_names)

calculate_statistics.calculate_statistics(all_counts, 'church_wellesley')
