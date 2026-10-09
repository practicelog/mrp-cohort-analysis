import filename_helpers
import pandas as pd
import matplotlib.pyplot as plt

church_wellesley_ct_names = ['5350063.03',
                      '5350063.04',
                      '5350063.05',
                      '5350063.06',
                      '5350064.00',
                      '5350066.00',
                      ]

all_counts_fname = filename_helpers.get_all_counts_data_fname()
all_counts = pd.read_csv(all_counts_fname, dtype = {'ctuid_2021' : 'str'})

church_wellesley_counts = all_counts[all_counts['ctuid_2021'].isin(church_wellesley_ct_names)]